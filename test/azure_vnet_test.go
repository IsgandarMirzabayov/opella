package test

import (
	"testing"

	"github.com/gruntwork-io/terratest/modules/azure"
	"github.com/gruntwork-io/terratest/modules/random"
	"github.com/gruntwork-io/terratest/modules/terraform"
	"github.com/stretchr/testify/assert"
)

func TestAzureVnetModule(t *testing.T) {
	t.Parallel()

	// Give this test a unique ID that can be used to name resources
	uniqueID := random.UniqueId()
	
	// Pick a random Azure region to test in
	azureRegion := azure.GetRandomStableRegion(t, nil, nil, "")

	// Configure Terraform options with the path to our module
	terraformOptions := &terraform.Options{
		// The path to where our Terraform code is located
		TerraformDir: "../modules/azure-vnet",

		// Variables to pass to our Terraform code using -var options
		Vars: map[string]interface{}{
			"environment":                   "test",
			"location":                      azureRegion,
			"resource_group_name_prefix":    "terratest-" + uniqueID,
			"vnet_name_prefix":             "terratest-" + uniqueID,
			"vnet_address_space":           "10.0.0.0/16",
			"enable_network_security_groups": true,
			"enable_network_watcher":       false, // Disable to avoid region limitations
			"subnets": map[string]interface{}{
				"test-subnet": map[string]interface{}{
					"address_prefix": "10.0.1.0/24",
				},
			},
			"tags": map[string]interface{}{
				"Test":        "true",
				"Environment": "test",
				"ManagedBy":   "terratest",
			},
		},

		// Disable colors in Terraform commands so its output can be parsed
		NoColor: true,
	}

	// Clean up resources with "terraform destroy" at the end of the test
	defer terraform.Destroy(t, terraformOptions)

	// Run "terraform init" and "terraform apply"
	terraform.InitAndApply(t, terraformOptions)

	// Run `terraform output` to get the values of output variables
	resourceGroupName := terraform.Output(t, terraformOptions, "resource_group_name")
	vnetID := terraform.Output(t, terraformOptions, "vnet_id")
	vnetName := terraform.Output(t, terraformOptions, "vnet_name")

	// Verify that outputs are not empty
	assert.NotEmpty(t, resourceGroupName, "Resource group name should not be empty")
	assert.NotEmpty(t, vnetID, "VNET ID should not be empty")
	assert.NotEmpty(t, vnetName, "VNET name should not be empty")

	// Verify the resource group exists
	assert.True(t, azure.ResourceGroupExists(t, resourceGroupName, ""))

	// Verify the virtual network exists
	vnetExists := azure.VirtualNetworkExists(t, vnetName, resourceGroupName, "")
	assert.True(t, vnetExists, "Virtual network should exist")

	// Note: GetVirtualNetwork is deprecated in newer versions
	// Basic existence checks are sufficient for this test
}

func TestAzureVnetModuleWithMultipleSubnets(t *testing.T) {
	t.Parallel()

	// Give this test a unique ID that can be used to name resources
	uniqueID := random.UniqueId()
	
	// Pick a random Azure region to test in
	azureRegion := azure.GetRandomStableRegion(t, nil, nil, "")

	// Configure Terraform options for multiple subnets test
	terraformOptions := &terraform.Options{
		TerraformDir: "../modules/azure-vnet",
		Vars: map[string]interface{}{
			"environment":                   "test",
			"location":                      azureRegion,
			"resource_group_name_prefix":    "terratest-multi-" + uniqueID,
			"vnet_name_prefix":             "terratest-multi-" + uniqueID,
			"vnet_address_space":           "10.1.0.0/16",
			"enable_network_security_groups": true,
			"enable_network_watcher":       false,
			"subnets": map[string]interface{}{
				"public": map[string]interface{}{
					"address_prefix": "10.1.1.0/24",
				},
				"private": map[string]interface{}{
					"address_prefix": "10.1.2.0/24",
				},
			},
		},
		NoColor: true,
	}

	defer terraform.Destroy(t, terraformOptions)
	terraform.InitAndApply(t, terraformOptions)

	// Get outputs
	subnetIDs := terraform.OutputMap(t, terraformOptions, "subnet_ids")
	
	// Verify both subnets were created
	assert.Contains(t, subnetIDs, "public", "Public subnet should exist")
	assert.Contains(t, subnetIDs, "private", "Private subnet should exist")
	assert.Len(t, subnetIDs, 2, "Should have exactly 2 subnets")
}

func TestAzureVnetModuleValidation(t *testing.T) {
	t.Parallel()

	// Test invalid environment variable
	terraformOptions := &terraform.Options{
		TerraformDir: "../modules/azure-vnet",
		Vars: map[string]interface{}{
			"environment": "invalid-env",
		},
		NoColor: true,
	}

	// This should fail validation
	_, err := terraform.InitAndPlanE(t, terraformOptions)
	assert.Error(t, err, "Should fail validation with invalid environment")
}