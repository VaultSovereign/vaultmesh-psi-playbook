# Deployment Guide

## Overview

This guide provides step-by-step instructions for deploying VaultMesh PSI Swarm to production.

## Prerequisites Checklist

Before beginning deployment:

- [ ] AWS account with appropriate permissions
- [ ] GCP project with appropriate permissions
- [ ] Terraform >= 1.5.0 installed
- [ ] kubectl >= 1.28.0 installed
- [ ] Helm >= 3.13.0 installed
- [ ] AWS CLI configured
- [ ] gcloud CLI configured
- [ ] Vault Enterprise license obtained
- [ ] TLS certificates prepared (or cert-manager configured)
- [ ] S3 bucket for Terraform state created
- [ ] DynamoDB table for state locking created
- [ ] GCS bucket for Terraform state created

## Deployment Phases

### Phase 1: Infrastructure Setup (Day 1-2)

#### 1.1 Prepare Terraform Backend

**AWS:**
```bash
# Create S3 bucket for state
aws s3api create-bucket \
  --bucket vaultmesh-psi-terraform-state \
  --region us-east-1

# Enable versioning
aws s3api put-bucket-versioning \
  --bucket vaultmesh-psi-terraform-state \
  --versioning-configuration Status=Enabled

# Enable encryption
aws s3api put-bucket-encryption \
  --bucket vaultmesh-psi-terraform-state \
  --server-side-encryption-configuration '{
    "Rules": [{
      "ApplyServerSideEncryptionByDefault": {
        "SSEAlgorithm": "AES256"
      }
    }]
  }'

# Create DynamoDB table for locking
aws dynamodb create-table \
  --table-name vaultmesh-terraform-locks \
  --attribute-definitions AttributeName=LockID,AttributeType=S \
  --key-schema AttributeName=LockID,KeyType=HASH \
  --billing-mode PAY_PER_REQUEST
```

**GCP:**
```bash
# Create GCS bucket for state
gsutil mb -l us-west1 gs://vaultmesh-psi-terraform-state-dr/

# Enable versioning
gsutil versioning set on gs://vaultmesh-psi-terraform-state-dr/
```

#### 1.2 Deploy AWS Infrastructure

```bash
cd terraform/aws

# Copy and customize variables
cp terraform.tfvars.example terraform.tfvars
# Edit terraform.tfvars with your values

# Initialize Terraform
terraform init

# Review plan
terraform plan -out=tfplan

# Apply infrastructure
terraform apply tfplan

# Save outputs
terraform output -json > outputs.json
```

#### 1.3 Deploy GCP DR Infrastructure

```bash
cd terraform/gcp

# Copy and customize variables
cp terraform.tfvars.example terraform.tfvars
# Edit terraform.tfvars with your values

# Initialize Terraform
terraform init

# Review plan
terraform plan -out=tfplan

# Apply infrastructure
terraform apply tfplan

# Save outputs
terraform output -json > outputs.json
```

### Phase 2: Kubernetes Access (Day 2)

#### 2.1 Configure kubectl for AWS

```bash
# Update kubeconfig
aws eks update-kubeconfig \
  --region us-east-1 \
  --name production-vaultmesh-psi

# Verify access
kubectl get nodes
kubectl cluster-info
```

#### 2.2 Configure kubectl for GCP

```bash
# Update kubeconfig
gcloud container clusters get-credentials production-vaultmesh-psi-dr \
  --region us-west1 \
  --project your-project-id

# Verify access
kubectl get nodes
kubectl cluster-info
```

### Phase 3: Install Prerequisites (Day 2-3)

#### 3.1 Install cert-manager

```bash
# Add Jetstack Helm repository
helm repo add jetstack https://charts.jetstack.io
helm repo update

# Install cert-manager
helm install cert-manager jetstack/cert-manager \
  --namespace cert-manager \
  --create-namespace \
  --version v1.13.0 \
  --set installCRDs=true

# Verify installation
kubectl get pods -n cert-manager
```

#### 3.2 Create TLS ClusterIssuers

```bash
cat <<EOF | kubectl apply -f -
apiVersion: cert-manager.io/v1
kind: ClusterIssuer
metadata:
  name: letsencrypt-prod
spec:
  acme:
    server: https://acme-v02.api.letsencrypt.org/directory
    email: admin@vaultmesh.io
    privateKeySecretRef:
      name: letsencrypt-prod
    solvers:
    - http01:
        ingress:
          class: nginx
EOF
```

#### 3.3 Install NGINX Ingress Controller

```bash
helm repo add ingress-nginx https://kubernetes.github.io/ingress-nginx
helm repo update

helm install ingress-nginx ingress-nginx/ingress-nginx \
  --namespace ingress-nginx \
  --create-namespace \
  --set controller.service.type=LoadBalancer \
  --set controller.service.annotations."service\.beta\.kubernetes\.io/aws-load-balancer-internal"="true"

# Get LoadBalancer IP
kubectl get svc -n ingress-nginx ingress-nginx-controller
```

#### 3.4 Create Vault License Secret

```bash
kubectl create namespace vault

kubectl create secret generic vault-enterprise-license \
  --from-file=license.hclic=vault-license.hclic \
  --namespace vault
```

#### 3.5 Create Vault TLS Secret (if not using cert-manager)

```bash
kubectl create secret tls vault-tls \
  --cert=vault.crt \
  --key=vault.key \
  --namespace vault
```

### Phase 4: Deploy VaultMesh PSI Swarm (Day 3-4)

#### 4.1 Customize Helm Values

```bash
cd helm/vaultmesh-psi-swarm

# Review and customize production values
cp values-production.yaml my-values.yaml
# Edit my-values.yaml with your specific settings
```

Key values to customize:
- `global.domain` - Your domain
- Vault auto-unseal KMS key ID
- IAM role ARNs for service accounts
- Resource requests/limits
- Ingress hosts

#### 4.2 Deploy to AWS (Primary)

```bash
# Install Helm chart
helm install vaultmesh-psi-swarm . \
  -f my-values.yaml \
  --namespace vault \
  --create-namespace \
  --timeout 10m

# Verify deployment
kubectl get pods -n vault
helm status vaultmesh-psi-swarm -n vault
```

#### 4.3 Initialize Vault

```bash
# Initialize Vault (first time only)
kubectl exec -n vault vault-0 -- vault operator init \
  -key-shares=5 \
  -key-threshold=3 \
  -format=json > vault-keys.json

# IMPORTANT: Store vault-keys.json securely!

# If auto-unseal is configured, Vault should unseal automatically
kubectl exec -n vault vault-0 -- vault status
```

#### 4.4 Configure Vault

```bash
# Login to Vault
export VAULT_ROOT_TOKEN=$(cat vault-keys.json | jq -r .root_token)
kubectl exec -n vault vault-0 -- vault login $VAULT_ROOT_TOKEN

# Enable audit logging
kubectl exec -n vault vault-0 -- vault audit enable file \
  file_path=/vault/audit/audit.log

# Enable Kubernetes auth
kubectl exec -n vault vault-0 -- vault auth enable kubernetes

# Configure Kubernetes auth
kubectl exec -n vault vault-0 -- vault write auth/kubernetes/config \
  kubernetes_host="https://\$KUBERNETES_SERVICE_HOST:\$KUBERNETES_SERVICE_PORT"

# Create policy for PSI compute
kubectl exec -n vault vault-0 -- vault policy write psi-compute - <<EOF
path "secret/data/psi/*" {
  capabilities = ["read", "list"]
}
EOF

# Create role for PSI compute
kubectl exec -n vault vault-0 -- vault write auth/kubernetes/role/psi-compute \
  bound_service_account_names=vaultmesh-psi-swarm \
  bound_service_account_namespaces=vault \
  policies=psi-compute \
  ttl=1h
```

#### 4.5 Deploy to GCP (DR)

```bash
# Switch to GCP context
kubectl config use-context gke_<project>_us-west1_production-vaultmesh-psi-dr

# Deploy Helm chart
helm install vaultmesh-psi-swarm helm/vaultmesh-psi-swarm/ \
  -f my-values.yaml \
  --namespace vault \
  --create-namespace \
  --timeout 10m
```

#### 4.6 Configure Vault Replication

```bash
# On primary (AWS)
kubectl exec -n vault vault-0 -- vault write -f sys/replication/dr/primary/enable

# Get secondary token
DR_TOKEN=$(kubectl exec -n vault vault-0 -- \
  vault write -field=token sys/replication/dr/primary/secondary-token \
  id=gcp-dr)

# On secondary (GCP)
kubectl exec -n vault vault-0 -- \
  vault write sys/replication/dr/secondary/enable token=$DR_TOKEN

# Verify replication
kubectl exec -n vault vault-0 -- \
  vault read sys/replication/dr/status
```

### Phase 5: Verification (Day 4)

#### 5.1 Verify All Components

```bash
# Check Vault pods
kubectl get pods -n vault -l app.kubernetes.io/name=vault

# Check PSI compute pods
kubectl get pods -n vault -l role=psi-compute

# Check Vault status
kubectl exec -n vault vault-0 -- vault status

# Check replication status
kubectl exec -n vault vault-0 -- vault read sys/replication/dr/status
```

#### 5.2 Verify Network Policies

```bash
# List network policies
kubectl get networkpolicies -n vault

# Test connectivity
kubectl run -it --rm debug \
  --image=nicolaka/netshoot \
  --restart=Never -- curl -k https://vault:8200/v1/sys/health
```

#### 5.3 Verify Monitoring

```bash
# Check metrics endpoints
kubectl port-forward -n vault vault-0 9090:9090
curl http://localhost:9090/metrics
```

#### 5.4 Run Synthetic Tests

```bash
# Test Vault API
export VAULT_ADDR=https://vault.vaultmesh.io:8200
vault status

# Test PSI computation
# (Add your specific PSI test here)
```

### Phase 6: Post-Deployment (Day 5)

#### 6.1 Configure Monitoring Alerts

```bash
# Create PagerDuty integration
# Configure alert rules
# Test alert routing
```

#### 6.2 Configure Backup Schedule

```bash
# Verify backup CronJob
kubectl get cronjob -n vault

# Test manual backup
kubectl create job --from=cronjob/vault-backup vault-backup-manual -n vault
```

#### 6.3 Update Documentation

```bash
# Document:
# - Actual resource IDs
# - Deployed versions
# - Custom configurations
# - Access procedures
# - On-call contacts
```

#### 6.4 Security Hardening Review

```bash
# Run security scans
trivy k8s --report summary cluster

# Review IAM policies
# Verify network policies
# Check pod security standards
# Audit Vault policies
```

## Go-Live Checklist

Before directing production traffic:

- [ ] All infrastructure deployed successfully
- [ ] Vault initialized and unsealed
- [ ] Replication configured and healthy
- [ ] TLS certificates valid
- [ ] Monitoring and alerting configured
- [ ] Backup and restore tested
- [ ] DR failover tested
- [ ] Security scans passed
- [ ] Performance tested under load
- [ ] Runbooks updated and reviewed
- [ ] On-call rotation established
- [ ] Stakeholders notified
- [ ] Rollback plan documented

## Rollback Plan

If issues are discovered:

1. **Stop new deployments**
2. **Document the issue**
3. **Execute rollback:**
   ```bash
   helm rollback vaultmesh-psi-swarm -n vault
   ```
4. **Verify rollback successful**
5. **Notify stakeholders**
6. **Root cause analysis**

## Maintenance Windows

Schedule regular maintenance:

- **Weekly**: Apply security patches
- **Monthly**: Update Kubernetes versions
- **Quarterly**: Full DR test
- **Annually**: Complete infrastructure refresh

## Support

For deployment issues:
- **Slack**: #vaultmesh-psi-platform
- **Email**: platform-team@vaultmesh.io
- **On-call**: PagerDuty escalation

---

**Last Updated**: 2025-10-27  
**Maintained By**: Platform Engineering Team
