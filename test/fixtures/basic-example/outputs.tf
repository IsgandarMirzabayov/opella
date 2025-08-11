output "resource_group_name" {
  description = "Name of the resource group"
  value       = module.test_vnet.resource_group_name
}

output "resource_group_id" {
  description = "ID of the resource group"
  value       = module.test_vnet.resource_group_id
}

output "vnet_name" {
  description = "Name of the virtual network"
  value       = module.test_vnet.vnet_name
}

output "vnet_id" {
  description = "ID of the virtual network"
  value       = module.test_vnet.vnet_id
}

output "subnet_ids" {
  description = "Map of subnet names to their IDs"
  value       = module.test_vnet.subnet_ids
}

output "subnet_names" {
  description = "Map of subnet names to their full names"
  value       = module.test_vnet.subnet_names
}

output "network_security_group_ids" {
  description = "Map of subnet names to their NSG IDs"
  value       = module.test_vnet.network_security_group_ids
}