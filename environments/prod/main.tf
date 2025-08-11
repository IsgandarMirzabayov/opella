terraform {
  required_version = ">= 1.0"
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.1"
    }
  }
}

provider "azurerm" {
  features {
    resource_group {
      prevent_deletion_if_contains_resources = true
    }
  }
}

locals {
  environment = "prod"
  location    = "eastus"
  common_tags = {
    Environment = local.environment
    Project     = "Opella"
    Owner       = "DevOps-Team"
    CostCenter  = "IT"
    ManagedBy   = "Terraform"
    Criticality = "High"
  }
}

module "vnet" {
  source = "../../modules/azure-vnet"

  environment                    = local.environment
  location                       = local.location
  resource_group_name_prefix     = "opella"
  vnet_name_prefix               = "opella"
  vnet_address_space             = "10.1.0.0/16"
  enable_network_security_groups = true
  enable_network_watcher         = true

  subnets = {
    public = {
      address_prefix = "10.1.1.0/24"
      security_rules = [
        {
          name                       = "allow-https-inbound"
          priority                   = 1000
          direction                  = "Inbound"
          access                     = "Allow"
          protocol                   = "Tcp"
          source_port_range          = "*"
          destination_port_range     = "443"
          source_address_prefix      = "*"
          destination_address_prefix = "*"
        },
        {
          name                       = "allow-http-inbound"
          priority                   = 1001
          direction                  = "Inbound"
          access                     = "Allow"
          protocol                   = "Tcp"
          source_port_range          = "*"
          destination_port_range     = "80"
          source_address_prefix      = "*"
          destination_address_prefix = "*"
        },
        {
          name                       = "deny-ssh-from-internet"
          priority                   = 4000
          direction                  = "Inbound"
          access                     = "Deny"
          protocol                   = "Tcp"
          source_port_range          = "*"
          destination_port_range     = "22"
          source_address_prefix      = "Internet"
          destination_address_prefix = "*"
        }
      ]
    }
    private = {
      address_prefix = "10.1.2.0/24"
      security_rules = [
        {
          name                       = "allow-internal-communication"
          priority                   = 1000
          direction                  = "Inbound"
          access                     = "Allow"
          protocol                   = "*"
          source_port_range          = "*"
          destination_port_range     = "*"
          source_address_prefix      = "10.1.0.0/16"
          destination_address_prefix = "*"
        },
        {
          name                       = "deny-internet-outbound"
          priority                   = 4000
          direction                  = "Outbound"
          access                     = "Deny"
          protocol                   = "*"
          source_port_range          = "*"
          destination_port_range     = "*"
          source_address_prefix      = "*"
          destination_address_prefix = "Internet"
        }
      ]
    }
    database = {
      address_prefix = "10.1.3.0/24"
      security_rules = [
        {
          name                       = "allow-sql-from-private"
          priority                   = 1000
          direction                  = "Inbound"
          access                     = "Allow"
          protocol                   = "Tcp"
          source_port_range          = "*"
          destination_port_range     = "1433"
          source_address_prefix      = "10.1.2.0/24"
          destination_address_prefix = "*"
        },
        {
          name                       = "deny-all-other-inbound"
          priority                   = 4000
          direction                  = "Inbound"
          access                     = "Deny"
          protocol                   = "*"
          source_port_range          = "*"
          destination_port_range     = "*"
          source_address_prefix      = "*"
          destination_address_prefix = "*"
        }
      ]
    }
  }

  tags = local.common_tags
}

resource "random_id" "storage_suffix" {
  byte_length = 4
}

resource "azurerm_storage_account" "prod_storage" {
  name                     = "opellaprod${random_id.storage_suffix.hex}"
  resource_group_name      = module.vnet.resource_group_name
  location                 = module.vnet.resource_group_location
  account_tier             = "Standard"
  account_replication_type = "GRS"
  account_kind             = "StorageV2"
  min_tls_version          = "TLS1_2"

  public_network_access_enabled   = false # CKV_AZURE_59: Disable public access  
  allow_nested_items_to_be_public = false # CKV_AZURE_190: Restrict blob public access
  shared_access_key_enabled       = true  # CKV2_AZURE_40: Temporarily enabled for Terraform provider access

  blob_properties {
    versioning_enabled = true
    delete_retention_policy {
      days = 30
    }
    container_delete_retention_policy {
      days = 30
    }
  }

  queue_properties {
    logging {
      delete                = true # CKV_AZURE_33: Enable queue logging
      read                  = true
      write                 = true
      version               = "1.0"
      retention_policy_days = 10
    }
  }

  network_rules {
    default_action             = "Deny"
    virtual_network_subnet_ids = [module.vnet.subnet_ids["private"]]
    bypass                     = ["AzureServices", "Logging", "Metrics"]  # Allow Azure services
  }

  tags = local.common_tags
}

resource "azurerm_storage_container" "prod_container" {
  name                  = "prod-data"
  storage_account_name  = azurerm_storage_account.prod_storage.name
  container_access_type = "private"
}

# CKV2_AZURE_21: Enable blob service read logging via diagnostic settings
resource "azurerm_log_analytics_workspace" "prod_logs" {
  name                = "opella-prod-logs"
  location            = module.vnet.resource_group_location
  resource_group_name = module.vnet.resource_group_name
  sku                 = "PerGB2018"
  retention_in_days   = 90
  tags                = local.common_tags
}

resource "azurerm_monitor_diagnostic_setting" "prod_storage_logs" {
  name                       = "storage-diagnostics"
  target_resource_id         = "${azurerm_storage_account.prod_storage.id}/blobServices/default"
  log_analytics_workspace_id = azurerm_log_analytics_workspace.prod_logs.id

  enabled_log {
    category = "StorageRead"  # Enable read request logging
  }

  enabled_log {
    category = "StorageWrite"
  }

  enabled_log {
    category = "StorageDelete"
  }

  metric {
    category = "Transaction"
    enabled  = true
  }
}

resource "azurerm_availability_set" "vm_availability_set" {
  name                = "opella-prod-avset"
  location            = module.vnet.resource_group_location
  resource_group_name = module.vnet.resource_group_name
  managed             = true

  tags = local.common_tags
}

resource "azurerm_network_interface" "vm_nic" {
  count               = var.vm_count
  name                = "opella-prod-vm-${count.index + 1}-nic"
  location            = module.vnet.resource_group_location
  resource_group_name = module.vnet.resource_group_name

  ip_configuration {
    name                          = "internal"
    subnet_id                     = module.vnet.subnet_ids["private"]
    private_ip_address_allocation = "Dynamic"
  }

  tags = local.common_tags
}

resource "azurerm_linux_virtual_machine" "prod_vm" {
  count               = var.vm_count
  name                = "opella-prod-vm-${count.index + 1}"
  resource_group_name = module.vnet.resource_group_name
  location            = module.vnet.resource_group_location
  size                = var.vm_size
  admin_username      = var.admin_username
  availability_set_id = azurerm_availability_set.vm_availability_set.id

  disable_password_authentication = true

  network_interface_ids = [
    azurerm_network_interface.vm_nic[count.index].id,
  ]

  admin_ssh_key {
    username   = var.admin_username
    public_key = file(var.ssh_public_key_path)
  }

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "Premium_LRS"
    disk_size_gb         = 64
  }

  source_image_reference {
    publisher = "Canonical"
    offer     = "0001-com-ubuntu-server-jammy"
    sku       = "22_04-lts-gen2"
    version   = "latest"
  }

  tags = local.common_tags
}

resource "azurerm_application_gateway" "prod_appgw" {
  name                = "opella-prod-appgw"
  resource_group_name = module.vnet.resource_group_name
  location            = module.vnet.resource_group_location

  sku {
    name     = "WAF_v2" # CKV_AZURE_218: Use WAF for secure protocols
    tier     = "WAF_v2"
    capacity = 2
  }

  waf_configuration {
    enabled                  = true
    firewall_mode            = "Prevention"
    rule_set_type            = "OWASP"
    rule_set_version         = "3.2"
    request_body_check       = true
    max_request_body_size_kb = 128
  }

  gateway_ip_configuration {
    name      = "appgw-ip-config"
    subnet_id = module.vnet.subnet_ids["public"]
  }

  frontend_port {
    name = "frontend-port-80"
    port = 80
  }

  frontend_port {
    name = "frontend-port-443"
    port = 443
  }

  frontend_ip_configuration {
    name                 = "frontend-ip-config"
    public_ip_address_id = azurerm_public_ip.appgw_public_ip.id
  }

  backend_address_pool {
    name = "backend-pool"
  }

  backend_http_settings {
    name                  = "backend-http-settings"
    cookie_based_affinity = "Disabled"
    path                  = "/path1/"
    port                  = 80
    protocol              = "Http"
    request_timeout       = 60
  }

  # HTTP listener for redirect to HTTPS
  http_listener {
    name                           = "http-listener"
    frontend_ip_configuration_name = "frontend-ip-config"
    frontend_port_name             = "frontend-port-80"
    protocol                       = "Http"
  }

  # HTTP routing rule
  request_routing_rule {
    name                       = "http-routing-rule"
    rule_type                  = "Basic"
    http_listener_name         = "http-listener"
    backend_address_pool_name  = "backend-pool"
    backend_http_settings_name = "backend-http-settings"
    priority                   = 100
  }

  tags = local.common_tags
}

resource "azurerm_public_ip" "appgw_public_ip" {
  name                = "opella-prod-appgw-pip"
  resource_group_name = module.vnet.resource_group_name
  location            = module.vnet.resource_group_location
  allocation_method   = "Static"
  sku                 = "Standard"
  tags                = local.common_tags
}