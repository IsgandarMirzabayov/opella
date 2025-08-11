locals {
  common_tags = merge(var.tags, {
    Module      = "azure-vnet"
    Environment = var.environment
    Region      = var.location
  })
}

resource "azurerm_resource_group" "vnet" {
  name     = "${var.resource_group_name_prefix}-${var.environment}-${var.location}-rg"
  location = var.location
  tags     = local.common_tags
}

resource "azurerm_virtual_network" "main" {
  name                = "${var.vnet_name_prefix}-${var.environment}-${var.location}-vnet"
  address_space       = [var.vnet_address_space]
  location            = azurerm_resource_group.vnet.location
  resource_group_name = azurerm_resource_group.vnet.name
  tags                = local.common_tags
}

resource "azurerm_subnet" "subnets" {
  for_each = var.subnets

  name                 = each.key
  resource_group_name  = azurerm_resource_group.vnet.name
  virtual_network_name = azurerm_virtual_network.main.name
  address_prefixes     = [each.value.address_prefix]
  
  # Add service endpoints for storage access
  service_endpoints = each.key == "private" ? ["Microsoft.Storage"] : null

  dynamic "delegation" {
    for_each = each.value.delegation != null ? [each.value.delegation] : []
    content {
      name = delegation.value.name
      service_delegation {
        name    = delegation.value.service_delegation.name
        actions = delegation.value.service_delegation.actions
      }
    }
  }
}

resource "azurerm_network_security_group" "subnet_nsgs" {
  for_each = var.enable_network_security_groups ? var.subnets : {}

  name                = "${each.key}-nsg"
  location            = azurerm_resource_group.vnet.location
  resource_group_name = azurerm_resource_group.vnet.name
  tags                = local.common_tags

  dynamic "security_rule" {
    for_each = each.value.security_rules != null ? each.value.security_rules : []
    content {
      name                       = security_rule.value.name
      priority                   = security_rule.value.priority
      direction                  = security_rule.value.direction
      access                     = security_rule.value.access
      protocol                   = security_rule.value.protocol
      source_port_range          = security_rule.value.source_port_range
      destination_port_range     = security_rule.value.destination_port_range
      source_address_prefix      = security_rule.value.source_address_prefix
      destination_address_prefix = security_rule.value.destination_address_prefix
    }
  }
}

resource "azurerm_subnet_network_security_group_association" "subnet_nsg_associations" {
  for_each = var.enable_network_security_groups ? var.subnets : {}

  subnet_id                 = azurerm_subnet.subnets[each.key].id
  network_security_group_id = azurerm_network_security_group.subnet_nsgs[each.key].id
}

resource "azurerm_network_watcher" "main" {
  count = var.enable_network_watcher ? 1 : 0

  name                = "${var.vnet_name_prefix}-${var.environment}-${var.location}-nw"
  location            = azurerm_resource_group.vnet.location
  resource_group_name = azurerm_resource_group.vnet.name
  tags                = local.common_tags
}