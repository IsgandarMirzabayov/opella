# Azure Virtual Network Module

This Terraform module creates a comprehensive Azure Virtual Network (VNET) with associated networking resources including subnets, network security groups, and optional network watcher.

## Features

- **Reusable VNET Module**: Create consistent virtual networks across environments
- **Flexible Subnet Configuration**: Support for multiple subnets with custom configurations
- **Security by Default**: Network Security Groups with customizable security rules
- **Network Monitoring**: Optional Network Watcher for monitoring and diagnostics
- **Resource Tagging**: Comprehensive tagging strategy for resource management
- **Environment Isolation**: Support for multiple environments with proper naming conventions

## Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                    Resource Group                           │
│  ┌─────────────────────────────────────────────────────────┐│
│  │                Virtual Network                          ││
│  │  ┌─────────────────┐  ┌─────────────────┐             ││
│  │  │  Public Subnet  │  │ Private Subnet  │             ││
│  │  │  10.0.1.0/24   │  │  10.0.2.0/24   │             ││
│  │  │                 │  │                 │             ││
│  │  │     NSG         │  │      NSG        │             ││
│  │  └─────────────────┘  └─────────────────┘             ││
│  └─────────────────────────────────────────────────────────┘│
│                                                             │
│  Network Watcher (Optional)                                 │
└─────────────────────────────────────────────────────────────┘
```

## Usage

### Basic Example

```hcl
module "vnet" {
  source = "./modules/azure-vnet"

  environment = "dev"
  location    = "East US"
  
  vnet_address_space = "10.0.0.0/16"
  
  subnets = {
    public = {
      address_prefix = "10.0.1.0/24"
    }
    private = {
      address_prefix = "10.0.2.0/24"
    }
  }
  
  tags = {
    Project = "MyProject"
    Owner   = "DevOps Team"
  }
}
```

### Advanced Example with Custom Security Rules

```hcl
module "vnet" {
  source = "./modules/azure-vnet"

  environment                     = "prod"
  location                        = "East US"
  resource_group_name_prefix      = "mycompany"
  vnet_name_prefix               = "mycompany"
  vnet_address_space             = "10.1.0.0/16"
  enable_network_security_groups = true
  enable_network_watcher         = true

  subnets = {
    web = {
      address_prefix = "10.1.1.0/24"
      security_rules = [
        {
          name                       = "allow-https"
          priority                   = 1000
          direction                  = "Inbound"
          access                     = "Allow"
          protocol                   = "Tcp"
          source_port_range          = "*"
          destination_port_range     = "443"
          source_address_prefix      = "*"
          destination_address_prefix = "*"
        }
      ]
    }
    app = {
      address_prefix = "10.1.2.0/24"
      security_rules = [
        {
          name                       = "allow-from-web"
          priority                   = 1000
          direction                  = "Inbound"
          access                     = "Allow"
          protocol                   = "Tcp"
          source_port_range          = "*"
          destination_port_range     = "8080"
          source_address_prefix      = "10.1.1.0/24"
          destination_address_prefix = "*"
        }
      ]
    }
    database = {
      address_prefix = "10.1.3.0/24"
      delegation = {
        name = "sql-delegation"
        service_delegation = {
          name = "Microsoft.Sql/managedInstances"
          actions = [
            "Microsoft.Network/virtualNetworks/subnets/join/action",
            "Microsoft.Network/virtualNetworks/subnets/prepareNetworkPolicies/action",
            "Microsoft.Network/virtualNetworks/subnets/unprepareNetworkPolicies/action"
          ]
        }
      }
    }
  }

  tags = {
    Environment = "prod"
    Project     = "MyProject"
    Owner       = "Platform Team"
    CostCenter  = "IT"
  }
}
```

## Security Considerations

This module implements several security best practices:

1. **Network Segmentation**: Separate subnets for different tiers (web, app, database)
2. **Network Security Groups**: Default deny rules with explicit allow rules for required traffic
3. **Subnet Delegation**: Support for Azure service subnet delegation when required
4. **Network Monitoring**: Optional Network Watcher for traffic analysis and diagnostics

## Naming Conventions

Resources are named using the following pattern:
- Resource Group: `{prefix}-{environment}-{location}-rg`
- Virtual Network: `{prefix}-{environment}-{location}-vnet`
- Subnets: `{subnet-name}` (as defined in the subnets map)
- NSGs: `{subnet-name}-nsg`
- Network Watcher: `{prefix}-{environment}-{location}-nw`

## Tagging Strategy

All resources are tagged with:
- `Module`: "azure-vnet"
- `Environment`: The environment name
- `Region`: The Azure region
- Additional tags from the `tags` variable

## Examples

See the [examples](../../examples) directory for complete usage examples:
- [Basic VNET](../../examples/basic-vnet)
- [Multi-tier Architecture](../../examples/multi-tier)
- [Hub and Spoke](../../examples/hub-spoke)

## Terraform Docs

<!-- BEGIN_TF_DOCS -->
<!-- This section will be auto-generated by terraform-docs -->
<!-- END_TF_DOCS -->

## Contributing

1. Follow the existing code style and conventions
2. Add tests for new features
3. Update documentation as needed
4. Run pre-commit hooks before submitting

## License

This module is licensed under the MIT License.