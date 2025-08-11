# Opella Terraform Infrastructure Makefile

.PHONY: help init fmt validate lint security plan apply destroy clean test docs

# Default environment
ENV ?= dev

help: ## Display this help screen
	@echo "Opella Terraform Infrastructure Commands"
	@echo "======================================"
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | sort | awk 'BEGIN {FS = ":.*?## "}; {printf "\033[36m%-20s\033[0m %s\n", $$1, $$2}'

init: ## Initialize Terraform for specified environment
	@echo "Initializing Terraform for $(ENV) environment..."
	cd environments/$(ENV) && terraform init

fmt: ## Format all Terraform files
	@echo "Formatting Terraform files..."
	terraform fmt -recursive .

validate: ## Validate all Terraform configurations
	@echo "Validating module..."
	cd modules/azure-vnet && terraform init && terraform validate
	@echo "Validating dev environment..."
	cd environments/dev && terraform init && terraform validate
	@echo "Validating prod environment..."
	cd environments/prod && terraform init && terraform validate

lint: ## Run tflint on all Terraform files
	@echo "Running tflint..."
	tflint --init
	find . -name "*.tf" -not -path "*/.terraform/*" | xargs -I {} dirname {} | sort -u | xargs -I {} tflint {}

security: ## Run security scans
	@echo "Running Checkov security scan..."
	checkov -d . --framework terraform --skip-check CKV2_AZURE_1,CKV2_AZURE_18,CKV_AZURE_50
	@echo "Running tfsec security scan..."
	tfsec .

plan: init ## Generate Terraform plan for specified environment
	@echo "Creating Terraform plan for $(ENV) environment..."
	cd environments/$(ENV) && terraform plan -out=tfplan

apply: ## Apply Terraform plan for specified environment
	@echo "Applying Terraform plan for $(ENV) environment..."
	cd environments/$(ENV) && terraform apply tfplan

destroy: init ## Destroy infrastructure for specified environment
	@echo "Destroying infrastructure for $(ENV) environment..."
	@read -p "Are you sure you want to destroy $(ENV) environment? [y/N] " confirm; \
	if [ "$$confirm" = "y" ] || [ "$$confirm" = "Y" ]; then \
		cd environments/$(ENV) && terraform destroy; \
	else \
		echo "Destroy cancelled."; \
	fi

clean: ## Clean Terraform state and cache files
	@echo "Cleaning Terraform files..."
	find . -name ".terraform" -type d -exec rm -rf {} + 2>/dev/null || true
	find . -name "terraform.tfstate*" -type f -delete 2>/dev/null || true
	find . -name ".terraform.lock.hcl" -type f -delete 2>/dev/null || true

test: ## Run module tests
	@echo "Running module tests..."
	cd test && go test -v -timeout 30m

docs: ## Generate documentation
	@echo "Generating documentation..."
	terraform-docs markdown table --output-file README.md --output-mode inject modules/azure-vnet
	terraform-docs markdown table --output-file README.md --output-mode inject environments/dev
	terraform-docs markdown table --output-file README.md --output-mode inject environments/prod

pre-commit: fmt validate lint security ## Run all pre-commit checks
	@echo "All pre-commit checks completed!"

ci: pre-commit docs ## Run complete CI pipeline locally
	@echo "CI pipeline completed!"

# Environment-specific shortcuts
dev-plan: ## Plan dev environment
	$(MAKE) plan ENV=dev

dev-apply: ## Apply dev environment
	$(MAKE) apply ENV=dev

prod-plan: ## Plan prod environment
	$(MAKE) plan ENV=prod

prod-apply: ## Apply prod environment
	$(MAKE) apply ENV=prod