terraform {
  required_version = ">= 1.0"
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.0"
    }
  }
}

provider "azurerm" {
  features {}
}

module "test_vnet" {
  source = "../../../modules/azure-vnet"

  environment                    = var.environment
  location                       = var.location
  resource_group_name_prefix     = var.resource_group_name_prefix
  vnet_name_prefix               = var.vnet_name_prefix
  vnet_address_space             = var.vnet_address_space
  enable_network_security_groups = var.enable_network_security_groups
  enable_network_watcher         = var.enable_network_watcher
  subnets                        = var.subnets
  tags                           = var.tags
}