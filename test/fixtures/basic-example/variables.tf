variable "environment" {
  description = "Environment name"
  type        = string
  default     = "test"
}

variable "location" {
  description = "Azure region"
  type        = string
  default     = "East US"
}

variable "resource_group_name_prefix" {
  description = "Resource group name prefix"
  type        = string
  default     = "terratest"
}

variable "vnet_name_prefix" {
  description = "VNET name prefix"
  type        = string
  default     = "terratest"
}

variable "vnet_address_space" {
  description = "VNET address space"
  type        = string
  default     = "10.0.0.0/16"
}

variable "enable_network_security_groups" {
  description = "Enable NSGs"
  type        = bool
  default     = true
}

variable "enable_network_watcher" {
  description = "Enable Network Watcher"
  type        = bool
  default     = false
}

variable "subnets" {
  description = "Subnet configuration"
  type = map(object({
    address_prefix = string
    delegation = optional(object({
      name = string
      service_delegation = object({
        name    = string
        actions = list(string)
      })
    }))
    security_rules = optional(list(object({
      name                       = string
      priority                   = number
      direction                  = string
      access                     = string
      protocol                   = string
      source_port_range          = string
      destination_port_range     = string
      source_address_prefix      = string
      destination_address_prefix = string
    })))
  }))
  default = {
    "test-subnet" = {
      address_prefix = "10.0.1.0/24"
    }
  }
}

variable "tags" {
  description = "Resource tags"
  type        = map(string)
  default = {
    Test      = "true"
    ManagedBy = "terratest"
  }
}