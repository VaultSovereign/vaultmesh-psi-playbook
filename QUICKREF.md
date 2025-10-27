# VaultMesh PSI Swarm - Quick Reference

## Essential Commands

### Terraform

```bash
# Format
terraform fmt -recursive terraform/

# Initialize
cd terraform/aws && terraform init

# Plan
terraform plan -var-file=terraform.tfvars -out=tfplan

# Apply
terraform apply tfplan

# Destroy
terraform destroy -var-file=terraform.tfvars
```

### Helm

```bash
# Install
helm install vaultmesh-psi-swarm helm/vaultmesh-psi-swarm/ \
  -f helm/vaultmesh-psi-swarm/values-production.yaml \
  --namespace vault --create-namespace

# Upgrade
helm upgrade vaultmesh-psi-swarm helm/vaultmesh-psi-swarm/ \
  -f helm/vaultmesh-psi-swarm/values-production.yaml \
  --namespace vault

# Rollback
helm rollback vaultmesh-psi-swarm -n vault

# Uninstall
helm uninstall vaultmesh-psi-swarm -n vault
```

### Vault Operations

```bash
# Status
kubectl exec -n vault vault-0 -- vault status

# Unseal (if needed)
kubectl exec -n vault vault-0 -- vault operator unseal <key>

# Login
kubectl exec -n vault vault-0 -- vault login <token>

# List secrets
kubectl exec -n vault vault-0 -- vault kv list secret/

# Read secret
kubectl exec -n vault vault-0 -- vault kv get secret/path/to/secret

# Backup
kubectl exec -n vault vault-0 -- \
  vault operator raft snapshot save /tmp/backup.snap

# Restore
kubectl exec -n vault vault-0 -- \
  vault operator raft snapshot restore /tmp/backup.snap
```

### Kubernetes

```bash
# Get pods
kubectl get pods -n vault

# View logs
kubectl logs -n vault vault-0 --tail=100 -f

# Exec into pod
kubectl exec -it -n vault vault-0 -- /bin/sh

# Port forward
kubectl port-forward -n vault vault-0 8200:8200

# Scale deployment
kubectl scale deployment psi-compute --replicas=10 -n vault

# Restart deployment
kubectl rollout restart deployment psi-compute -n vault
```

## File Structure

```
vaultmesh-psi-playbook/
├── terraform/                 # Infrastructure as Code
│   ├── aws/                  # AWS primary region
│   │   ├── main.tf
│   │   ├── variables.tf
│   │   └── outputs.tf
│   ├── gcp/                  # GCP DR region
│   │   ├── main.tf
│   │   ├── variables.tf
│   │   └── outputs.tf
│   └── modules/              # Reusable modules
│       ├── vpc/
│       ├── eks/
│       ├── gke/
│       └── vault/
├── helm/                      # Kubernetes manifests
│   └── vaultmesh-psi-swarm/
│       ├── Chart.yaml
│       ├── values.yaml       # Default values
│       ├── values-dev.yaml
│       ├── values-staging.yaml
│       ├── values-production.yaml
│       └── templates/        # K8s resource templates
├── policies/                  # Policy as Code
│   ├── sentinel/             # Terraform policies
│   │   ├── cost-management.sentinel
│   │   ├── security-compliance.sentinel
│   │   └── pci-dss-compliance.sentinel
│   └── opa/                  # Kubernetes policies
│       ├── container-security.rego
│       ├── network-security.rego
│       └── resource-quotas.rego
├── .github/workflows/         # CI/CD pipelines
│   ├── terraform-lint.yml
│   ├── helm-validate.yml
│   └── security-audit.yml
├── docs/                      # Documentation
│   ├── compliance/
│   │   ├── soc2.md
│   │   └── pci-dss.md
│   ├── runbooks/
│   │   ├── vault-sealed.md
│   │   └── disaster-recovery.md
│   └── DEPLOYMENT.md
└── README.md                  # Main documentation
```

## Environment Configuration

### Development
- AWS region: us-east-1
- Vault replicas: 1
- PSI nodes: 2
- Auto-scaling: 1-3
- Backups: Disabled
- Monitoring: Disabled

### Staging
- AWS region: us-east-1
- Vault replicas: 3
- PSI nodes: 3
- Auto-scaling: 2-6
- Backups: 30 days
- Monitoring: Enabled

### Production
- AWS primary: us-east-1
- GCP DR: us-west1
- Vault replicas: 5
- PSI nodes: 10
- Auto-scaling: 5-20
- Backups: 90 days
- Monitoring: Enabled
- Compliance: Full

## Key Resources

### AWS
- VPC: `10.0.0.0/16`
- Private subnets: 3 (one per AZ)
- Public subnets: 3 (one per AZ)
- NAT Gateways: 3 (HA)
- EKS cluster: `production-vaultmesh-psi`
- KMS keys: vault-unseal, logs-encryption

### GCP
- VPC: `10.1.0.0/16`
- Pods: `10.2.0.0/16`
- Services: `10.3.0.0/16`
- GKE cluster: `production-vaultmesh-psi-dr`
- Cloud KMS: vault-unseal, data-encryption

## Compliance Checklist

### SOC2
- [x] Encryption at rest (KMS)
- [x] Encryption in transit (TLS 1.2+)
- [x] Audit logging (365 days)
- [x] Access control (RBAC)
- [x] Network segmentation
- [x] Backup retention (90 days)
- [x] Monitoring & alerting

### PCI-DSS
- [x] Network segmentation (1.2)
- [x] System hardening (2.2)
- [x] Data encryption (3.4, 4.1)
- [x] Access control (8.2)
- [x] Audit logging (10.2, 10.7)
- [x] Vulnerability scanning (11.3)
- [x] Risk management (12.3)

## Monitoring & Alerts

### Key Metrics
- Vault seal status
- Cluster health
- Pod status
- CPU/Memory utilization
- Network traffic
- Error rates
- Request latency

### Alert Levels
- **P0**: Service down, data loss
- **P1**: Degraded performance
- **P2**: Resource saturation
- **P3**: Policy violations

## Security Scanning

### Automated Scans
- Daily: Container vulnerabilities
- On PR: Infrastructure security
- On PR: Secret scanning
- Weekly: K8s security posture
- Monthly: External pen-test

### Tools
- Checkov (Terraform)
- tfsec (Terraform)
- Trivy (Containers)
- Gitleaks (Secrets)
- Kubescape (Kubernetes)
- OPA (Policies)

## Disaster Recovery

### RPO/RTO
- **RPO**: 15 minutes
- **RTO**: 30 minutes
- **Availability**: 99.99%

### DR Process
1. Detect outage (5 min)
2. Activate DR (10 min)
3. Cutover traffic (10 min)
4. Validate (5 min)

### Testing Schedule
- Monthly: DR drill
- Quarterly: Full failover
- Annual: Tabletop exercise

## Support Contacts

- **Platform Team**: platform-team@vaultmesh.io
- **Security**: security@vaultmesh.io
- **On-call**: PagerDuty escalation
- **Slack**: #vaultmesh-psi-platform

## Useful Links

- [Terraform Docs](https://www.terraform.io/docs)
- [Helm Docs](https://helm.sh/docs/)
- [Vault Docs](https://www.vaultproject.io/docs)
- [Kubernetes Docs](https://kubernetes.io/docs/)
- [SOC2 Framework](https://www.aicpa.org/soc2)
- [PCI-DSS Standards](https://www.pcisecuritystandards.org/)

---

**Version**: 1.0.0  
**Last Updated**: 2025-10-27
