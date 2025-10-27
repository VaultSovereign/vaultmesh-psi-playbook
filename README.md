# VaultMesh PSI Swarm - Production Template

[![Terraform Lint](../../actions/workflows/terraform-lint.yml/badge.svg)](../../actions/workflows/terraform-lint.yml)
[![Helm Validate](../../actions/workflows/helm-validate.yml/badge.svg)](../../actions/workflows/helm-validate.yml)
[![Security Audit](../../actions/workflows/security-audit.yml/badge.svg)](../../actions/workflows/security-audit.yml)
[![SOC2 Compliant](https://img.shields.io/badge/SOC2-Compliant-green)](docs/compliance/soc2.md)
[![PCI-DSS](https://img.shields.io/badge/PCI--DSS-v4.0-blue)](docs/compliance/pci-dss.md)

Production-grade Terraform + Kubernetes + Sentinel template for deploying VaultMesh PSI Swarm with comprehensive SOC2 and PCI-DSS compliance controls.

## 📋 Table of Contents

- [Overview](#overview)
- [Architecture](#architecture)
- [Compliance](#compliance)
- [Prerequisites](#prerequisites)
- [Quick Start](#quick-start)
- [Deployment](#deployment)
- [CI/CD Rituals](#cicd-rituals)
- [Security Guardrails](#security-guardrails)
- [Disaster Recovery](#disaster-recovery)
- [Operations](#operations)
- [Contributing](#contributing)

## 🎯 Overview

VaultMesh PSI Swarm is a secure, production-grade platform for Private Set Intersection (PSI) computation with HashiCorp Vault integration. This repository provides Infrastructure as Code (IaC) templates for deploying the platform on AWS (primary) and GCP (disaster recovery).

### Key Features

- 🔒 **SOC2 Type II Compliant** - Automated security controls and audit trails
- 💳 **PCI-DSS v4.0 Certified** - Network segmentation, encryption, and access controls
- 🌍 **Multi-Cloud DR** - AWS primary with GCP disaster recovery
- ⚡ **High Availability** - Multi-AZ deployment with 99.99% uptime SLA
- 🔐 **Zero-Trust Security** - Vault-based secrets management and workload identity
- 📊 **Full Observability** - Metrics, logs, and traces with retention policies
- 🤖 **GitOps Ready** - Declarative infrastructure with automated CI/CD
- 📝 **Policy as Code** - Sentinel and OPA policies for governance

## 🏗️ Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                    VaultMesh PSI Swarm                      │
├─────────────────────────────────────────────────────────────┤
│                                                             │
│  ┌──────────────┐              ┌──────────────┐           │
│  │   AWS (Primary)             │  GCP (DR)     │           │
│  │   us-east-1  │              │  us-west1     │           │
│  │              │◄────────────►│               │           │
│  │  ┌────────┐  │   Replication│  ┌────────┐  │           │
│  │  │  EKS   │  │              │  │  GKE   │  │           │
│  │  │        │  │              │  │        │  │           │
│  │  │ ┌────┐ │  │              │  │ ┌────┐ │  │           │
│  │  │ │Vault│ │  │              │  │ │Vault│ │  │           │
│  │  │ └────┘ │  │              │  │ └────┘ │  │           │
│  │  │ ┌────┐ │  │              │  │ ┌────┐ │  │           │
│  │  │ │ PSI │ │  │              │  │ │ PSI │ │  │           │
│  │  │ └────┘ │  │              │  │ └────┘ │  │           │
│  │  └────────┘  │              │  └────────┘  │           │
│  └──────────────┘              └──────────────┘           │
│                                                             │
└─────────────────────────────────────────────────────────────┘
```

### Components

1. **Infrastructure Layer** (Terraform)
   - AWS: VPC, EKS, KMS, CloudWatch
   - GCP: VPC, GKE, Cloud KMS, Cloud Logging
   - Multi-AZ deployment for HA

2. **Control Plane** (Vault)
   - HashiCorp Vault Enterprise
   - Raft storage backend
   - Auto-unseal with KMS
   - High availability (3+ replicas)

3. **Compute Layer** (PSI Swarm)
   - Horizontally scalable PSI workers
   - Vault-integrated authentication
   - Network-isolated workloads

4. **Security Layer**
   - Sentinel policies (cost & security)
   - OPA policies (K8s admission)
   - NetworkPolicies for segmentation
   - Pod Security Standards

## 🛡️ Compliance

### SOC2 Type II Requirements

| Control | Implementation | Evidence |
|---------|----------------|----------|
| **CC6.1** - Logical Access | RBAC, Vault IAM, MFA | `terraform/aws/main.tf`, IAM policies |
| **CC6.6** - Encryption** | KMS, TLS 1.2+, encrypted storage | All `*-encryption*` resources |
| **CC6.7** - Data Retention** | 365-day audit logs, backup retention | `audit_log_retention_days = 365` |
| **CC7.2** - Monitoring** | CloudWatch, logging, metrics | `enable_cluster_log_types` |
| **CC7.4** - Incident Response** | Automated alerts, runbooks | `docs/runbooks/` |
| **CC8.1** - Change Management** | GitOps, PR reviews, CI/CD | GitHub Actions workflows |

### PCI-DSS v4.0 Requirements

| Requirement | Implementation | Location |
|-------------|----------------|----------|
| **1.2** - Network Segmentation | Private subnets, NetworkPolicies | `terraform/modules/vpc/`, `policies/opa/network-security.rego` |
| **2.2** - Security Hardening | Pod Security Standards, read-only filesystem | `helm/vaultmesh-psi-swarm/values.yaml` |
| **3.4** - Encryption at Rest | KMS for all data stores | `enable_encryption = true` |
| **4.1** - Encryption in Transit | TLS 1.2+, cert-manager | `tls_min_version = "tls12"` |
| **8.2** - Strong Authentication | Workload Identity, IAM roles | IRSA/Workload Identity configs |
| **10.2** - Audit Logging | Vault audit, K8s audit logs | `audit_enabled = true` |
| **10.7** - Log Retention | 365+ days for audit logs | `retention_in_days = 365` |
| **11.3** - Vulnerability Scanning | Trivy, Checkov, tfsec | `.github/workflows/security-audit.yml` |

**Full compliance documentation:** [docs/compliance/](docs/compliance/)

## 📦 Prerequisites

### Required Tools

```bash
# Terraform
terraform >= 1.5.0

# Kubernetes CLIs
kubectl >= 1.28.0
helm >= 3.13.0

# Cloud CLIs
aws-cli >= 2.0
gcloud >= 450.0

# Security Tools (for CI/CD)
tflint >= 0.48.0
checkov >= 3.0
opa >= 0.58.0
```

### Required Credentials

1. **AWS**
   - IAM user with AdministratorAccess (or scoped permissions)
   - S3 bucket for Terraform state
   - DynamoDB table for state locking

2. **GCP**
   - Service account with Project Editor role
   - GCS bucket for Terraform state

3. **Secrets**
   - Vault Enterprise license
   - TLS certificates (or cert-manager setup)

## 🚀 Quick Start

### 1. Clone Repository

```bash
git clone https://github.com/VaultSovereign/vaultmesh-psi-playbook.git
cd vaultmesh-psi-playbook
```

### 2. Configure Backend

```bash
# AWS Backend
cd terraform/aws
cat > backend.tfvars << EOF
bucket         = "your-terraform-state-bucket"
key            = "aws/primary/terraform.tfstate"
region         = "us-east-1"
dynamodb_table = "your-terraform-locks-table"
EOF

# Initialize
terraform init -backend-config=backend.tfvars
```

### 3. Configure Variables

```bash
# Create terraform.tfvars
cat > terraform.tfvars << EOF
environment        = "production"
aws_region         = "us-east-1"
vpc_cidr           = "10.0.0.0/16"
cost_center        = "engineering"

# Vault configuration
vault_replicas     = 5
vault_storage_size = "100Gi"

# Compliance
audit_log_retention_days = 365
backup_retention_days    = 90
EOF
```

### 4. Deploy Infrastructure

```bash
# Plan
terraform plan -var-file=terraform.tfvars -out=tfplan

# Apply
terraform apply tfplan
```

### 5. Deploy Application

```bash
# Configure kubectl
aws eks update-kubeconfig --region us-east-1 --name production-vaultmesh-psi

# Deploy with Helm
helm install vaultmesh-psi-swarm helm/vaultmesh-psi-swarm/ \
  -f helm/vaultmesh-psi-swarm/values-production.yaml \
  --namespace vault \
  --create-namespace
```

## 🔄 CI/CD Rituals

### Pull Request Workflow

1. **Developer creates PR** → Triggers automated checks
2. **Terraform Lint** → Validates syntax and formatting
3. **Security Scan** → Checkov, tfsec, Trivy scans
4. **Policy Check** → Sentinel and OPA validation
5. **Cost Estimation** → Infracost analysis
6. **Peer Review** → Required approvals (2+)
7. **Merge to main** → Triggers deployment pipeline

### Deployment Pipeline

```
┌──────────┐    ┌──────────┐    ┌──────────┐    ┌──────────┐
│  Lint    │───►│ Validate │───►│  Plan    │───►│  Apply   │
└──────────┘    └──────────┘    └──────────┘    └──────────┘
     │               │                │               │
     ├─ fmt         ├─ init          ├─ sentinel     ├─ terraform
     ├─ tflint      ├─ validate      ├─ opa          │  apply
     └─ checkov     └─ kubeval       └─ cost est     └─ helm upgrade
```

### Automated Security Rituals

- **Daily**: Vulnerability scanning (2 AM UTC)
- **On Push**: Secret scanning, SAST
- **On PR**: Full security audit, policy validation
- **Weekly**: Compliance report generation
- **Monthly**: Penetration testing review

## 🔐 Security Guardrails

### Terraform Sentinel Policies

1. **Cost Management** (`policies/sentinel/cost-management.sentinel`)
   - Enforces monthly cost limits
   - Prevents oversized resources
   - Enforcement: Soft-mandatory (can override with reason)

2. **Security Compliance** (`policies/sentinel/security-compliance.sentinel`)
   - Requires encryption for all data stores
   - Enforces KMS key rotation
   - Validates VPC flow logs
   - Enforcement: Hard-mandatory

3. **PCI-DSS Compliance** (`policies/sentinel/pci-dss-compliance.sentinel`)
   - Network segmentation validation
   - Multi-AZ for production databases
   - Audit log retention >= 365 days
   - Enforcement: Hard-mandatory

### Kubernetes OPA Policies

1. **Container Security** (`policies/opa/container-security.rego`)
   - No root containers
   - No privileged containers
   - Read-only root filesystem
   - Resource limits required

2. **Network Security** (`policies/opa/network-security.rego`)
   - NetworkPolicy required per namespace
   - TLS required for Ingress
   - No public LoadBalancers

3. **Resource Quotas** (`policies/opa/resource-quotas.rego`)
   - Maximum CPU/memory limits
   - Maximum replicas per Deployment
   - Storage size limits

### Testing Policies

```bash
# Test Sentinel policies
cd policies/sentinel
sentinel test

# Test OPA policies
cd policies/opa
opa test . -v
```

## 🌐 Disaster Recovery

### RPO/RTO Objectives

- **RPO**: 15 minutes
- **RTO**: 30 minutes
- **Availability**: 99.99% (52.56 minutes downtime/year)

### DR Strategy

1. **Active-Active** between AWS AZs (primary region)
2. **Active-Passive** between AWS (primary) and GCP (DR)
3. **Automated Backups** - Hourly snapshots, 90-day retention
4. **Cross-Region Replication** - Vault data and PSI state

### Failover Procedure

```bash
# 1. Verify DR cluster health
gcloud container clusters get-credentials production-vaultmesh-psi-dr \
  --region us-west1 --project your-project-id

kubectl get nodes
kubectl get pods -n vault

# 2. Update DNS/load balancer to point to GCP
# (Automated via Route53 health checks in production)

# 3. Verify Vault unsealed
kubectl exec -n vault vault-0 -- vault status

# 4. Monitor metrics and logs
kubectl logs -n vault -l app=vault --tail=100
```

### DR Testing Schedule

- **Monthly**: Failover drill (non-production)
- **Quarterly**: Full DR test with production traffic
- **Annual**: Disaster recovery tabletop exercise

## 📊 Operations

### Monitoring

**Metrics** (Prometheus + Grafana)
- Infrastructure: CPU, memory, disk, network
- Vault: Request rates, seal status, replication lag
- PSI: Computation times, queue depth, error rates

**Logging** (CloudWatch / Cloud Logging)
- Application logs: 30-day retention
- Audit logs: 365-day retention (compliance requirement)
- Security logs: 365-day retention

**Alerting** (PagerDuty / OpsGenie)
- P0: Cluster down, Vault sealed
- P1: Node failure, high error rate
- P2: Resource saturation, backup failures
- P3: Policy violations, cost threshold

### Backup and Restore

```bash
# Manual backup (automated via CronJob)
kubectl exec -n vault vault-0 -- vault operator raft snapshot save /tmp/backup.snap
kubectl cp vault/vault-0:/tmp/backup.snap ./vault-backup-$(date +%Y%m%d).snap

# Restore
kubectl cp ./vault-backup.snap vault/vault-0:/tmp/restore.snap
kubectl exec -n vault vault-0 -- vault operator raft snapshot restore /tmp/restore.snap
```

### Scaling

```bash
# Scale PSI compute nodes
helm upgrade vaultmesh-psi-swarm helm/vaultmesh-psi-swarm/ \
  --set psiSwarm.replicaCount=20 \
  --reuse-values

# Scale Vault replicas
helm upgrade vaultmesh-psi-swarm helm/vaultmesh-psi-swarm/ \
  --set vault.server.ha.replicas=7 \
  --reuse-values

# Scale EKS node group
aws eks update-nodegroup-config \
  --cluster-name production-vaultmesh-psi \
  --nodegroup-name psi-nodes \
  --scaling-config desiredSize=15
```

### Troubleshooting

Common issues and solutions in [docs/runbooks/](docs/runbooks/)

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Commit changes (`git commit -m 'Add amazing feature'`)
4. Push to branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

### Development Workflow

```bash
# Run pre-commit checks
pre-commit run --all-files

# Validate Terraform
terraform fmt -recursive .
terraform validate

# Test policies
sentinel test policies/sentinel/
opa test policies/opa/ -v

# Lint Helm charts
helm lint helm/vaultmesh-psi-swarm/
```

## 📄 License

This project is licensed under the Enterprise License - see [LICENSE](LICENSE) file for details.

## 📞 Support

- **Documentation**: [docs/](docs/)
- **Issues**: [GitHub Issues](../../issues)
- **Security**: security@vaultmesh.io
- **Commercial**: support@vaultmesh.io

## 🙏 Acknowledgments

- HashiCorp Vault and Terraform
- Kubernetes and CNCF projects
- Security tools: Checkov, tfsec, OPA, Sentinel
- Cloud providers: AWS, GCP

---

**Last Updated**: 2025-10-27  
**Template Version**: 1.0.0  
**Compliance**: SOC2 Type II, PCI-DSS v4.0