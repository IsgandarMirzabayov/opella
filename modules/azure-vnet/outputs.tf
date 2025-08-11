output "resource_group_name" {
  description = "Name of the created resource group"
  value       = azurerm_resource_group.vnet.name
}

output "resource_group_id" {
  description = "ID of the created resource group"
  value       = azurerm_resource_group.vnet.id
}

output "resource_group_location" {
  description = "Location of the created resource group"
  value       = azurerm_resource_group.vnet.location
}

output "vnet_name" {
  description = "Name of the virtual network"
  value       = azurerm_virtual_network.main.name
}

output "vnet_id" {
  description = "ID of the virtual network"
  value       = azurerm_virtual_network.main.id
}

output "vnet_address_space" {
  description = "Address space of the virtual network"
  value       = azurerm_virtual_network.main.address_space
}

output "subnet_ids" {
  description = "Map of subnet names to their IDs"
  value       = { for k, v in azurerm_subnet.subnets : k => v.id }
}

output "subnet_names" {
  description = "Map of subnet names to their full names"
  value       = { for k, v in azurerm_subnet.subnets : k => v.name }
}

output "subnet_address_prefixes" {
  description = "Map of subnet names to their address prefixes"
  value       = { for k, v in azurerm_subnet.subnets : k => v.address_prefixes[0] }
}

output "network_security_group_ids" {
  description = "Map of subnet names to their NSG IDs"
  value       = var.enable_network_security_groups ? { for k, v in azurerm_network_security_group.subnet_nsgs : k => v.id } : {}
}

output "network_watcher_id" {
  description = "ID of the Network Watcher"
  value       = var.enable_network_watcher ? azurerm_network_watcher.main[0].id : null
}