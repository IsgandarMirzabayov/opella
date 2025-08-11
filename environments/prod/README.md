# Production Environment

This directory contains the Terraform configuration for the production environment of the Opella infrastructure.

## Architecture

The production environment includes:

- **Virtual Network**: 10.1.0.0/16 CIDR block
- **Public Subnet**: 10.1.1.0/24 for Application Gateway and load balancers
- **Private Subnet**: 10.1.2.0/24 for application servers
- **Database Subnet**: 10.1.3.0/24 for database resources
- **Virtual Machines**: Multiple Ubuntu 22.04 LTS instances in availability set
- **Storage Account**: Geo-redundant storage with network restrictions
- **Application Gateway**: Layer 7 load balancer with SSL termination
- **Network Security Groups**: Restrictive security rules following least privilege

## Production Features

- **High Availability**: VMs deployed in availability set
- **Load Balancing**: Application Gateway for traffic distribution
- **Network Segmentation**: Separate subnets for different tiers
- **Storage Redundancy**: GRS storage for data durability
- **Enhanced Security**: Restrictive NSG rules and network policies
- **Monitoring**: Network Watcher enabled for diagnostics

## Resources Created

- Resource Group
- Virtual Network with 3 subnets (public, private, database)
- Network Security Groups with restrictive rules
- Multiple Virtual Machines (Standard_D2s_v3)
- Availability Set for VM high availability
- Storage Account with GRS replication
- Application Gateway with public IP
- Network Watcher for monitoring

## Prerequisites

1. **Azure CLI**: Installed and authenticated with production subscription
2. **Terraform**: Version 1.6.0 or later
3. **SSH Key**: Production SSH key available
4. **Permissions**: Contributor access to production subscription
5. **Approval**: Production deployment approval from team lead

## Deployment Process

⚠️ **IMPORTANT**: Production deployments require additional approvals and should follow the established change management process.

1. **Review Changes**: Ensure all changes are peer-reviewed
2. **Test in Dev**: Validate changes in development environment first
3. **Plan Review**: Review Terraform plan carefully
4. **Scheduled Deployment**: Deploy during maintenance windows
5. **Monitoring**: Monitor deployment and post-deployment health

## Quick Start

1. **Navigate to prod directory**:
   ```bash
   cd environments/prod
   ```

2. **Copy and configure variables**:
   ```bash
   cp terraform.tfvars.example terraform.tfvars
   # Edit terraform.tfvars with production values
   ```

3. **Initialize Terraform**:
   ```bash
   terraform init
   ```

4. **Plan the deployment**:
   ```bash
   terraform plan -out=tfplan
   ```

5. **Review the plan thoroughly**

6. **Apply with approval**:
   ```bash
   terraform apply tfplan
   ```

## Using Make Commands

From the root directory:

```bash
# Plan prod environment
make prod-plan

# Apply prod environment (requires approval)
make prod-apply

# Destroy prod environment (requires confirmation)
make destroy ENV=prod
```

## Configuration

### Variables

| Name | Description | Type | Default |
|------|-------------|------|---------|
| ssh_public_key_path | Path to SSH public key file | string | "~/.ssh/id_rsa.pub" |
| vm_size | Size of virtual machines | string | "Standard_D2s_v3" |
| vm_count | Number of VMs to create | number | 2 |
| admin_username | Admin username for VMs | string | "azureuser" |

### Outputs

| Name | Description |
|------|-------------|
| resource_group_name | Name of the resource group |
| vnet_id | ID of the virtual network |
| vm_private_ips | Private IP addresses of VMs |
| application_gateway_public_ip | Public IP of Application Gateway |
| storage_account_name | Name of the storage account |

## Security Considerations

### Network Security

- **No direct SSH access**: VMs are in private subnets only
- **Application Gateway**: Only entry point from internet
- **Database isolation**: Separate subnet with restrictive access
- **Network policies**: Explicit deny rules with specific allow rules

### Access Control

- **SSH Keys Only**: Password authentication disabled
- **Bastion Host**: Use Azure Bastion or jump host for VM access
- **Storage Access**: Network restrictions limit storage access
- **Monitoring**: All access logged and monitored

### Compliance

- **Data Encryption**: All data encrypted at rest and in transit
- **Network Segmentation**: Multi-tier architecture with proper isolation
- **Audit Logging**: Comprehensive logging for compliance requirements
- **Backup Strategy**: GRS storage with retention policies

## High Availability

- **Availability Set**: VMs distributed across fault domains
- **Application Gateway**: Multi-instance deployment
- **Storage Replication**: GRS for geographic redundancy
- **Health Monitoring**: Built-in health checks and monitoring

## Disaster Recovery

- **Geographic Replication**: Storage replicated to paired region
- **Infrastructure as Code**: Complete environment reproducible
- **Backup Procedures**: Regular automated backups
- **Recovery Testing**: Regular DR testing procedures

## Cost Management

The production environment uses:
- **Standard_D2s_v3** VMs (general purpose, production-ready)
- **GRS Storage** (higher cost but better durability)
- **Application Gateway v2** (standard tier for cost optimization)

Expected monthly cost: ~$200-400 USD (varies by usage and region)

## Monitoring and Alerting

- **Azure Monitor**: Comprehensive monitoring enabled
- **Network Watcher**: Network diagnostic capabilities
- **Application Gateway Metrics**: Request metrics and health status
- **VM Metrics**: CPU, memory, disk, and network monitoring

## Maintenance

### Regular Tasks

- **Security Updates**: Monthly security patching schedule
- **Certificate Renewal**: SSL certificate management
- **Backup Verification**: Regular backup restore testing
- **Performance Review**: Monthly performance analysis

### Change Management

1. All changes must be reviewed and approved
2. Changes deployed during maintenance windows
3. Rollback procedures documented and tested
4. Post-deployment validation required

## Troubleshooting

### Emergency Contacts

- **Platform Team**: platform-team@company.com
- **On-Call Engineer**: +1-555-ON-CALL
- **Escalation**: engineering-manager@company.com

### Common Issues

1. **Application Gateway Health**: Check backend pool health
2. **VM Connectivity**: Use Azure Bastion for access
3. **Storage Access**: Verify network rules for storage account
4. **Performance Issues**: Review Application Gateway and VM metrics

## Compliance and Auditing

- **SOC 2**: Infrastructure meets SOC 2 Type II requirements
- **GDPR**: Data residency and privacy controls implemented
- **Logging**: All administrative actions logged
- **Access Reviews**: Quarterly access reviews conducted

<!-- BEGIN_TF_DOCS -->
<!-- This section will be auto-generated by terraform-docs -->
<!-- END_TF_DOCS -->