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
      prevent_deletion_if_contains_resources = false
    }
  }
}

locals {
  environment = "dev"
  location    = "eastus"
  common_tags = {
    Environment = local.environment
    Project     = "Opella"
    Owner       = "DevOps-Team"
    CostCenter  = "IT"
    ManagedBy   = "Terraform"
  }
}

module "vnet" {
  source = "../../modules/azure-vnet"

  environment                    = local.environment
  location                       = local.location
  resource_group_name_prefix     = "opella"
  vnet_name_prefix               = "opella"
  vnet_address_space             = "10.0.0.0/16"
  enable_network_security_groups = true
  enable_network_watcher         = true

  subnets = {
    public = {
      address_prefix = "10.0.1.0/24"
      security_rules = [
        {
          name                       = "allow-ssh-inbound"
          priority                   = 1000
          direction                  = "Inbound"
          access                     = "Allow"
          protocol                   = "Tcp"
          source_port_range          = "*"
          destination_port_range     = "22"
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
        }
      ]
    }
    private = {
      address_prefix = "10.0.2.0/24"
      security_rules = [
        {
          name                       = "allow-internal-communication"
          priority                   = 1000
          direction                  = "Inbound"
          access                     = "Allow"
          protocol                   = "*"
          source_port_range          = "*"
          destination_port_range     = "*"
          source_address_prefix      = "10.0.0.0/16"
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

resource "azurerm_storage_account" "dev_storage" {
  name                     = "opelladev${random_id.storage_suffix.hex}"
  resource_group_name      = module.vnet.resource_group_name
  location                 = module.vnet.resource_group_location
  account_tier             = "Standard"
  account_replication_type = "GRS" # CKV_AZURE_206: Use replication
  account_kind             = "StorageV2"
  min_tls_version          = "TLS1_2" # CKV_AZURE_44: Use latest TLS

  public_network_access_enabled   = false # CKV_AZURE_59: Disable public access
  allow_nested_items_to_be_public = false # CKV_AZURE_190: Restrict blob public access
  shared_access_key_enabled       = true  # CKV2_AZURE_40: Temporarily enabled for Terraform provider access

  network_rules {
    default_action             = "Deny"                                    # CKV_AZURE_35: Default deny
    ip_rules                   = []                                        # Can add specific IPs if needed
    virtual_network_subnet_ids = [module.vnet.subnet_ids["private"]]      # Allow from private subnet
    bypass                     = ["AzureServices", "Logging", "Metrics"]  # Allow Azure services
  }

  blob_properties {
    versioning_enabled = true
    delete_retention_policy {
      days = 7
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

  tags = local.common_tags
}

resource "azurerm_storage_container" "dev_container" {
  name                  = "dev-data"
  storage_account_name  = azurerm_storage_account.dev_storage.name
  container_access_type = "private"
}

# CKV2_AZURE_21: Enable blob service read logging via diagnostic settings
resource "azurerm_log_analytics_workspace" "dev_logs" {
  name                = "opella-dev-logs"
  location            = module.vnet.resource_group_location
  resource_group_name = module.vnet.resource_group_name
  sku                 = "PerGB2018"
  retention_in_days   = 30
  tags                = local.common_tags
}

resource "azurerm_monitor_diagnostic_setting" "dev_storage_logs" {
  name                       = "storage-diagnostics"
  target_resource_id         = "${azurerm_storage_account.dev_storage.id}/blobServices/default"
  log_analytics_workspace_id = azurerm_log_analytics_workspace.dev_logs.id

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

resource "azurerm_public_ip" "vm_public_ip" {
  name                = "opella-dev-vm-pip"
  resource_group_name = module.vnet.resource_group_name
  location            = module.vnet.resource_group_location
  allocation_method   = "Static"
  sku                 = "Standard"
  tags                = local.common_tags
}

resource "azurerm_network_interface" "vm_nic" {
  name                = "opella-dev-vm-nic"
  location            = module.vnet.resource_group_location
  resource_group_name = module.vnet.resource_group_name

  ip_configuration {
    name                          = "internal"
    subnet_id                     = module.vnet.subnet_ids["public"]
    private_ip_address_allocation = "Dynamic"
    public_ip_address_id          = azurerm_public_ip.vm_public_ip.id
  }

  tags = local.common_tags
}

resource "azurerm_linux_virtual_machine" "dev_vm" {
  name                = "opella-dev-vm"
  resource_group_name = module.vnet.resource_group_name
  location            = module.vnet.resource_group_location
  size                = "Standard_B1s"
  admin_username      = "azureuser"

  disable_password_authentication = true

  network_interface_ids = [
    azurerm_network_interface.vm_nic.id,
  ]

  admin_ssh_key {
    username   = var.admin_username
    public_key = file(var.ssh_public_key_path)
  }

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "Premium_LRS"
  }

  source_image_reference {
    publisher = "Canonical"
    offer     = "0001-com-ubuntu-server-jammy"
    sku       = "22_04-lts-gen2"
    version   = "latest"
  }

  tags = local.common_tags
}