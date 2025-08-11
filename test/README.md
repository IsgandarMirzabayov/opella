# Module Tests

This directory contains automated tests for the Azure VNET Terraform module using [Terratest](https://terratest.gruntwork.io/).

## Prerequisites

1. **Go**: Version 1.21 or later
2. **Azure CLI**: Installed and authenticated
3. **Terraform**: Version 1.6.0 or later
4. **Azure Subscription**: With contributor permissions

## Running Tests

### Install Dependencies

```bash
cd test
go mod download
```

### Run All Tests

```bash
# Run all tests (takes 10-15 minutes)
go test -v -timeout 30m

# Run tests in parallel (faster)
go test -v -timeout 30m -parallel 3
```

### Run Specific Tests

```bash
# Run only basic VNET test
go test -v -timeout 30m -run TestAzureVnetModule

# Run only multi-subnet test
go test -v -timeout 30m -run TestAzureVnetModuleWithMultipleSubnets

# Run only validation test (fastest)
go test -v -timeout 5m -run TestAzureVnetModuleValidation
```

## Test Coverage

### TestAzureVnetModule
Tests basic VNET module functionality:
- Resource group creation
- Virtual network creation with correct address space
- Subnet creation
- Network Security Group creation
- Proper resource tagging
- Resource existence validation

### TestAzureVnetModuleWithMultipleSubnets
Tests multi-subnet configuration:
- Multiple subnet creation
- Proper subnet addressing
- NSG associations for each subnet

### TestAzureVnetModuleValidation
Tests Terraform validation:
- Input variable validation
- Configuration validation
- Error handling

## Test Structure

```
test/
├── azure_vnet_test.go          # Main test file
├── fixtures/                   # Test fixture configurations
│   └── basic-example/          # Basic module example
│       ├── main.tf
│       ├── variables.tf
│       └── outputs.tf
├── go.mod                      # Go module dependencies
└── README.md                   # This file
```

## Environment Variables

Tests can be configured using environment variables:

```bash
# Override default Azure region
export AZURE_LOCATION="West US 2"

# Skip cleanup for debugging (not recommended)
export SKIP_TEARDOWN=true

# Enable verbose Terraform output
export TF_LOG=DEBUG
```

## Troubleshooting

### Common Issues

1. **Authentication Errors**:
   ```bash
   az login
   az account set --subscription <subscription-id>
   ```

2. **Timeout Errors**:
   - Increase timeout: `-timeout 45m`
   - Run tests individually instead of in parallel

3. **Resource Conflicts**:
   - Ensure previous test resources are cleaned up
   - Use unique test IDs

4. **Permission Errors**:
   - Verify Azure subscription permissions
   - Ensure service principal has Contributor role

### Debugging Failed Tests

1. **Check Terraform Logs**:
   ```bash
   export TF_LOG=DEBUG
   go test -v -timeout 30m
   ```

2. **Manual Cleanup**:
   ```bash
   # List resource groups with terratest prefix
   az group list --query "[?starts_with(name, 'terratest-')].name" -o table
   
   # Delete specific resource group
   az group delete --name <resource-group-name> --yes --no-wait
   ```

3. **Skip Cleanup for Investigation**:
   ```bash
   export SKIP_TEARDOWN=true
   go test -v -timeout 30m -run TestAzureVnetModule
   ```

## CI/CD Integration

These tests are automatically run in GitHub Actions:

- **On Pull Requests**: All tests run to validate changes
- **On Push to Main**: Full test suite runs before deployment
- **Nightly**: Complete regression testing

See [`.github/workflows/module-test.yml`](../.github/workflows/module-test.yml) for CI configuration.

## Writing New Tests

To add new tests:

1. Create a new test function in `azure_vnet_test.go`
2. Follow the naming convention: `TestAzureVnet[Feature]`
3. Use unique resource names to avoid conflicts
4. Always defer `terraform.Destroy()`
5. Add appropriate assertions for your test case

Example:
```go
func TestAzureVnetNewFeature(t *testing.T) {
    t.Parallel()
    
    uniqueID := random.UniqueId()
    
    terraformOptions := &terraform.Options{
        TerraformDir: "../modules/azure-vnet",
        Vars: map[string]interface{}{
            // Your test variables
        },
        NoColor: true,
    }
    
    defer terraform.Destroy(t, terraformOptions)
    terraform.InitAndApply(t, terraformOptions)
    
    // Your assertions here
}
```

## Performance

- **Single test**: ~5-8 minutes
- **All tests parallel**: ~10-15 minutes
- **All tests sequential**: ~20-25 minutes

Tests create real Azure resources, so execution time depends on Azure API performance.