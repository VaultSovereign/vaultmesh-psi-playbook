# Runbook: Vault Sealed

## Symptom

- Alert: "Vault is sealed"
- Vault pods showing sealed status
- Applications unable to access secrets

## Impact

- **Severity**: P0 (Critical)
- **User Impact**: All applications dependent on Vault are unable to start or access secrets
- **Data Risk**: No data loss, but service unavailable

## Diagnosis

1. Check Vault pod status:
   ```bash
   kubectl get pods -n vault
   kubectl exec -n vault vault-0 -- vault status
   ```

2. Check Vault logs:
   ```bash
   kubectl logs -n vault vault-0 --tail=100
   ```

3. Verify auto-unseal configuration:
   ```bash
   # AWS
   aws kms describe-key --key-id <vault-unseal-key-id>
   
   # GCP
   gcloud kms keys describe vault-unseal \
     --keyring=<keyring-name> \
     --location=<region>
   ```

## Resolution

### Scenario 1: Auto-Unseal Failure

**Likely Cause**: KMS key access issue or IAM permissions

1. Verify KMS key is enabled:
   ```bash
   # AWS
   aws kms describe-key --key-id <key-id> | jq .KeyMetadata.Enabled
   ```

2. Check IAM role permissions:
   ```bash
   # Vault pods should have kms:Decrypt permission
   aws iam get-role --role-name <vault-role-name>
   ```

3. Restart Vault pods to retry auto-unseal:
   ```bash
   kubectl rollout restart statefulset/vault -n vault
   ```

### Scenario 2: Manual Unseal Required

**Likely Cause**: First-time initialization or auto-unseal not configured

1. Unseal Vault using unseal keys:
   ```bash
   kubectl exec -n vault vault-0 -- vault operator unseal <unseal-key-1>
   kubectl exec -n vault vault-0 -- vault operator unseal <unseal-key-2>
   kubectl exec -n vault vault-0 -- vault operator unseal <unseal-key-3>
   ```

2. Verify unsealed:
   ```bash
   kubectl exec -n vault vault-0 -- vault status
   ```

3. Repeat for other replicas if necessary.

### Scenario 3: Disaster Recovery

**Likely Cause**: Complete cluster failure

1. Failover to DR cluster (GCP):
   ```bash
   # Update kubeconfig
   gcloud container clusters get-credentials production-vaultmesh-psi-dr \
     --region us-west1 --project <project-id>
   
   # Verify Vault status
   kubectl exec -n vault vault-0 -- vault status
   ```

2. Update DNS to point to DR cluster

3. Monitor application recovery

## Post-Resolution

1. Document root cause
2. Update monitoring if false positive
3. Review and improve auto-unseal configuration
4. Conduct post-mortem if user-facing impact

## Prevention

- Enable auto-unseal with KMS
- Monitor KMS key status
- Regular DR drills
- Proper IAM role configuration
- Alert on Vault seal status changes

## Related Runbooks

- [KMS Key Rotation](./kms-rotation.md)
- [Disaster Recovery](./disaster-recovery.md)
- [Vault Backup and Restore](./vault-backup.md)

---

**Last Updated**: 2025-10-27  
**Owner**: Platform Team
