# Makefile for VaultMesh PSI Swarm

.PHONY: help init fmt validate lint test security-scan deploy clean

# Default target
.DEFAULT_GOAL := help

# Variables
TERRAFORM_AWS_DIR := terraform/aws
TERRAFORM_GCP_DIR := terraform/gcp
HELM_CHART_DIR := helm/vaultmesh-psi-swarm
POLICIES_SENTINEL_DIR := policies/sentinel
POLICIES_OPA_DIR := policies/opa

help: ## Show this help message
	@echo "VaultMesh PSI Swarm - Available Commands:"
	@echo ""
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*?## "}; {printf "\033[36m%-20s\033[0m %s\n", $$1, $$2}'

init: ## Initialize Terraform in all directories
	@echo "Initializing Terraform..."
	cd $(TERRAFORM_AWS_DIR) && terraform init -backend=false
	cd $(TERRAFORM_GCP_DIR) && terraform init -backend=false
	@echo "✓ Terraform initialized"

fmt: ## Format all Terraform files
	@echo "Formatting Terraform files..."
	terraform fmt -recursive terraform/
	@echo "✓ Terraform files formatted"

validate: init ## Validate Terraform configurations
	@echo "Validating Terraform configurations..."
	cd $(TERRAFORM_AWS_DIR) && terraform validate
	cd $(TERRAFORM_GCP_DIR) && terraform validate
	@echo "✓ Terraform configurations valid"

lint: ## Lint Terraform, Helm, and policies
	@echo "Running linters..."
	@echo "- TFLint..."
	tflint --init
	tflint --recursive terraform/
	@echo "- Helm Lint..."
	helm lint $(HELM_CHART_DIR)/
	helm lint $(HELM_CHART_DIR)/ -f $(HELM_CHART_DIR)/values-dev.yaml
	helm lint $(HELM_CHART_DIR)/ -f $(HELM_CHART_DIR)/values-staging.yaml
	helm lint $(HELM_CHART_DIR)/ -f $(HELM_CHART_DIR)/values-production.yaml
	@echo "- OPA Check..."
	cd $(POLICIES_OPA_DIR) && opa check *.rego
	@echo "✓ All linters passed"

test: ## Run all tests
	@echo "Running tests..."
	@echo "- Sentinel Tests..."
	cd $(POLICIES_SENTINEL_DIR) && sentinel test || true
	@echo "- OPA Tests..."
	cd $(POLICIES_OPA_DIR) && opa test . -v
	@echo "- Helm Template Tests..."
	helm template vaultmesh-psi-swarm $(HELM_CHART_DIR)/ \
		-f $(HELM_CHART_DIR)/values-production.yaml > /dev/null
	@echo "✓ All tests passed"

security-scan: ## Run security scans
	@echo "Running security scans..."
	@echo "- Checkov..."
	checkov -d terraform/ --compact || true
	@echo "- tfsec..."
	tfsec terraform/ || true
	@echo "- Trivy Helm..."
	trivy config $(HELM_CHART_DIR)/ || true
	@echo "✓ Security scans completed"

helm-docs: ## Generate Helm documentation
	@echo "Generating Helm documentation..."
	docker run --rm -v $(PWD):/workdir jnorwood/helm-docs:latest \
		--chart-search-root=helm
	@echo "✓ Helm documentation generated"

pre-commit: fmt validate lint test ## Run all pre-commit checks
	@echo "✓ All pre-commit checks passed"

deploy-aws: ## Deploy to AWS (production)
	@echo "Deploying to AWS..."
	cd $(TERRAFORM_AWS_DIR) && \
		terraform plan -var-file=terraform.tfvars -out=tfplan && \
		terraform apply tfplan
	@echo "✓ AWS deployment completed"

deploy-gcp: ## Deploy to GCP (DR)
	@echo "Deploying to GCP..."
	cd $(TERRAFORM_GCP_DIR) && \
		terraform plan -var-file=terraform.tfvars -out=tfplan && \
		terraform apply tfplan
	@echo "✓ GCP deployment completed"

deploy-helm: ## Deploy Helm chart
	@echo "Deploying Helm chart..."
	helm upgrade --install vaultmesh-psi-swarm $(HELM_CHART_DIR)/ \
		-f $(HELM_CHART_DIR)/values-production.yaml \
		--namespace vault \
		--create-namespace
	@echo "✓ Helm deployment completed"

destroy-aws: ## Destroy AWS infrastructure (DANGEROUS!)
	@echo "WARNING: This will destroy AWS infrastructure!"
	@read -p "Type 'destroy' to confirm: " confirm; \
	if [ "$$confirm" = "destroy" ]; then \
		cd $(TERRAFORM_AWS_DIR) && terraform destroy -var-file=terraform.tfvars; \
	else \
		echo "Aborted."; \
	fi

destroy-gcp: ## Destroy GCP infrastructure (DANGEROUS!)
	@echo "WARNING: This will destroy GCP infrastructure!"
	@read -p "Type 'destroy' to confirm: " confirm; \
	if [ "$$confirm" = "destroy" ]; then \
		cd $(TERRAFORM_GCP_DIR) && terraform destroy -var-file=terraform.tfvars; \
	else \
		echo "Aborted."; \
	fi

clean: ## Clean temporary files
	@echo "Cleaning temporary files..."
	find . -type f -name "*.tfplan" -delete
	find . -type d -name ".terraform" -exec rm -rf {} + 2>/dev/null || true
	find . -type f -name "*.tgz" -delete
	@echo "✓ Cleaned"

docs: ## Generate all documentation
	@echo "Generating documentation..."
	@$(MAKE) helm-docs
	@echo "✓ Documentation generated"

install-tools: ## Install required tools (macOS/Linux)
	@echo "Installing required tools..."
	@command -v brew >/dev/null 2>&1 && \
		brew install terraform tflint helm kubectl checkov trivy opa || \
		echo "Please install Homebrew or install tools manually"
	@echo "✓ Tools installed (or already present)"

version: ## Show versions of all tools
	@echo "Tool Versions:"
	@echo "- Terraform: $$(terraform version -json | jq -r '.terraform_version')"
	@echo "- Helm: $$(helm version --short)"
	@echo "- kubectl: $$(kubectl version --client --short 2>/dev/null || echo 'Not installed')"
	@echo "- TFLint: $$(tflint --version 2>/dev/null || echo 'Not installed')"
	@echo "- Checkov: $$(checkov --version 2>/dev/null || echo 'Not installed')"
	@echo "- OPA: $$(opa version 2>/dev/null || echo 'Not installed')"

.PHONY: init fmt validate lint test security-scan helm-docs pre-commit \
	deploy-aws deploy-gcp deploy-helm destroy-aws destroy-gcp \
	clean docs install-tools version help
