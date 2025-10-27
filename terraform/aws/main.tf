# VaultMesh PSI Swarm - AWS Primary Region
# Production-grade infrastructure for SOC2/PCI-DSS compliance

terraform {
  required_version = ">= 1.5.0"
  
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = "~> 2.23"
    }
    helm = {
      source  = "hashicorp/helm"
      version = "~> 2.11"
    }
  }

  backend "s3" {
    bucket         = "vaultmesh-psi-terraform-state"
    key            = "aws/primary/terraform.tfstate"
    region         = "us-east-1"
    encrypt        = true
    dynamodb_table = "vaultmesh-terraform-locks"
    
    # SOC2 Requirement: Enable versioning for state files
    versioning = true
  }
}

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Environment     = var.environment
      Project         = "VaultMesh-PSI-Swarm"
      ManagedBy       = "Terraform"
      CostCenter      = var.cost_center
      ComplianceLevel = "SOC2-PCI-DSS"
      DataClass       = "Confidential"
    }
  }
}

# VPC Module for network isolation (PCI-DSS requirement)
module "vpc" {
  source = "../modules/vpc"

  environment        = var.environment
  vpc_cidr           = var.vpc_cidr
  availability_zones = var.availability_zones
  
  # Enable VPC Flow Logs for SOC2 compliance
  enable_flow_logs = true
  
  tags = local.common_tags
}

# EKS Cluster for VaultMesh PSI Swarm
module "eks" {
  source = "../modules/eks"

  cluster_name       = "${var.environment}-vaultmesh-psi"
  cluster_version    = var.kubernetes_version
  
  vpc_id             = module.vpc.vpc_id
  subnet_ids         = module.vpc.private_subnet_ids
  
  # Node groups configuration
  node_groups = {
    vault_nodes = {
      desired_size   = var.vault_node_count
      min_size       = var.vault_node_min_count
      max_size       = var.vault_node_max_count
      instance_types = var.vault_instance_types
      
      labels = {
        role = "vault"
        tier = "control-plane"
      }
      
      taints = [{
        key    = "vault"
        value  = "true"
        effect = "NO_SCHEDULE"
      }]
    }
    
    psi_nodes = {
      desired_size   = var.psi_node_count
      min_size       = var.psi_node_min_count
      max_size       = var.psi_node_max_count
      instance_types = var.psi_instance_types
      
      labels = {
        role = "psi-compute"
        tier = "workload"
      }
    }
  }
  
  # Enable encryption at rest (PCI-DSS requirement)
  enable_encryption = true
  
  # Enable audit logging (SOC2 requirement)
  enable_cluster_log_types = [
    "api",
    "audit",
    "authenticator",
    "controllerManager",
    "scheduler"
  ]
  
  tags = local.common_tags
}

# Vault Enterprise Module
module "vault" {
  source = "../modules/vault"

  cluster_name    = module.eks.cluster_name
  namespace       = var.vault_namespace
  
  # High availability configuration
  ha_enabled      = true
  replicas        = var.vault_replicas
  
  # Enterprise features
  license_secret  = var.vault_license_secret
  
  # Storage backend
  storage_type    = "raft"
  storage_size    = var.vault_storage_size
  
  # TLS configuration (required for PCI-DSS)
  tls_enabled     = true
  tls_secret_name = var.vault_tls_secret
  
  # Audit logging
  audit_enabled   = true
  audit_path      = "/vault/audit"
  
  # Auto-unseal using AWS KMS (SOC2 best practice)
  auto_unseal = {
    type       = "awskms"
    kms_key_id = aws_kms_key.vault_unseal.id
    region     = var.aws_region
  }
  
  depends_on = [module.eks]
}

# KMS key for Vault auto-unseal
resource "aws_kms_key" "vault_unseal" {
  description             = "VaultMesh PSI Vault Auto-Unseal Key"
  deletion_window_in_days = 30
  enable_key_rotation     = true
  
  tags = merge(local.common_tags, {
    Name = "${var.environment}-vault-unseal-key"
  })
}

resource "aws_kms_alias" "vault_unseal" {
  name          = "alias/${var.environment}-vaultmesh-vault-unseal"
  target_key_id = aws_kms_key.vault_unseal.key_id
}

# CloudWatch Log Groups for audit trails
resource "aws_cloudwatch_log_group" "vault_audit" {
  name              = "/aws/vaultmesh/${var.environment}/vault-audit"
  retention_in_days = var.audit_log_retention_days
  
  kms_key_id = aws_kms_key.logs_encryption.arn
  
  tags = local.common_tags
}

resource "aws_kms_key" "logs_encryption" {
  description             = "VaultMesh PSI CloudWatch Logs Encryption"
  deletion_window_in_days = 30
  enable_key_rotation     = true
  
  tags = merge(local.common_tags, {
    Name = "${var.environment}-logs-encryption-key"
  })
}

locals {
  common_tags = {
    Environment     = var.environment
    Project         = "VaultMesh-PSI-Swarm"
    ManagedBy       = "Terraform"
    CostCenter      = var.cost_center
    ComplianceLevel = "SOC2-PCI-DSS"
  }
}
