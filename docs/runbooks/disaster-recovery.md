# Runbook: Disaster Recovery Failover

## Symptom

- Primary AWS region unavailable
- Multiple service degradations
- Regional AWS outage confirmed

## Impact

- **Severity**: P0 (Critical)
- **RTO**: 30 minutes
- **RPO**: 15 minutes
- **User Impact**: Service interruption during failover

## Pre-Requisites

- DR cluster in GCP is healthy
- Recent backup available (< 15 minutes old)
- DNS/Load balancer access
- GCP credentials configured

## Failover Procedure

### Phase 1: Assessment (5 minutes)

1. **Verify primary region is down:**
   ```bash
   # Check AWS region status
   curl -s https://status.aws.amazon.com/ | grep us-east-1
   
   # Check cluster health
   kubectl get nodes --context=aws-primary
   ```

2. **Verify DR cluster is healthy:**
   ```bash
   # Switch to DR context
   gcloud container clusters get-credentials production-vaultmesh-psi-dr \
     --region us-west1 --project <project-id>
   
   # Check cluster health
   kubectl get nodes
   kubectl get pods -A
   ```

3. **Check last replication timestamp:**
   ```bash
   kubectl exec -n vault vault-0 -- vault read sys/replication/status
   ```

### Phase 2: Activate DR (10 minutes)

1. **Promote DR Vault to primary:**
   ```bash
   # Stop replication
   kubectl exec -n vault vault-0 -- \
     vault write -f sys/replication/dr/secondary/promote
   
   # Verify promotion
   kubectl exec -n vault vault-0 -- \
     vault read sys/replication/dr/status
   ```

2. **Update Vault configuration:**
   ```bash
   helm upgrade vaultmesh-psi-swarm helm/vaultmesh-psi-swarm/ \
     --set vault.server.ha.enabled=true \
     --set vault.server.ha.replicas=5 \
     --reuse-values
   ```

3. **Verify Vault is unsealed and operational:**
   ```bash
   kubectl exec -n vault vault-0 -- vault status
   kubectl exec -n vault vault-0 -- vault auth list
   ```

### Phase 3: Traffic Cutover (10 minutes)

1. **Update DNS records:**
   ```bash
   # Update Route53 (or your DNS provider)
   aws route53 change-resource-record-sets \
     --hosted-zone-id <zone-id> \
     --change-batch file://dns-failover.json
   ```

   Example `dns-failover.json`:
   ```json
   {
     "Changes": [{
       "Action": "UPSERT",
       "ResourceRecordSet": {
         "Name": "vault.vaultmesh.io",
         "Type": "A",
         "TTL": 60,
         "ResourceRecords": [{"Value": "<gcp-lb-ip>"}]
       }
     }]
   }
   ```

2. **Verify DNS propagation:**
   ```bash
   dig vault.vaultmesh.io +short
   nslookup vault.vaultmesh.io
   ```

3. **Update application endpoints** (if hardcoded):
   ```bash
   # Update ConfigMaps
   kubectl patch configmap app-config \
     -p '{"data":{"VAULT_ADDR":"https://gcp-vault.vaultmesh.io:8200"}}'
   
   # Restart affected pods
   kubectl rollout restart deployment -l app=psi-compute
   ```

### Phase 4: Validation (5 minutes)

1. **Test Vault connectivity:**
   ```bash
   export VAULT_ADDR="https://vault.vaultmesh.io:8200"
   vault status
   vault token lookup
   ```

2. **Verify PSI compute workloads:**
   ```bash
   kubectl get pods -l role=psi-compute
   kubectl logs -l role=psi-compute --tail=20
   ```

3. **Run synthetic transactions:**
   ```bash
   # Test PSI computation
   curl -X POST https://api.vaultmesh.io/v1/psi/compute \
     -H "Authorization: Bearer $TOKEN" \
     -d @test-payload.json
   ```

4. **Monitor metrics:**
   - Check Grafana dashboards
   - Verify error rates are nominal
   - Confirm request rates recovering

### Phase 5: Communication

1. **Update status page:**
   - Incident declared
   - Failover completed
   - Service restored

2. **Notify stakeholders:**
   - Internal teams via Slack
   - Customers via email/status page
   - Management brief

## Rollback Procedure

If DR failover fails or issues discovered:

1. **Stop DR promotion:**
   ```bash
   kubectl exec -n vault vault-0 -- \
     vault write -f sys/replication/dr/secondary/disable
   ```

2. **Revert DNS changes:**
   ```bash
   aws route53 change-resource-record-sets \
     --hosted-zone-id <zone-id> \
     --change-batch file://dns-rollback.json
   ```

3. **Communicate rollback to teams**

## Post-Failover Tasks

1. **Monitor DR cluster closely:**
   - CPU/Memory utilization
   - Disk space
   - Application errors

2. **Review and adjust capacity:**
   ```bash
   # Scale up if needed
   kubectl scale deployment psi-compute --replicas=20
   ```

3. **Plan failback when primary recovers:**
   - Schedule maintenance window
   - Reverse replication
   - Sync data
   - Cutover during low traffic

## Failback Procedure

When primary AWS region recovers:

1. **Verify primary region health**
2. **Re-establish replication from DR to primary**
3. **Allow data sync to complete**
4. **Schedule failback maintenance window**
5. **Reverse the failover steps**
6. **Demote DR back to secondary**

## Testing

- **Monthly**: DR failover drill (non-production)
- **Quarterly**: Full DR test with production traffic
- **Annually**: Disaster scenario tabletop

## Metrics

Track failover metrics:
- Time to detect: < 5 minutes
- Time to decision: < 5 minutes
- Time to failover: < 20 minutes
- Total downtime: < 30 minutes (RTO)

## Related Runbooks

- [Vault Sealed](./vault-sealed.md)
- [Network Outage](./network-outage.md)
- [Vault Backup and Restore](./vault-backup.md)

---

**Last Updated**: 2025-10-27  
**Owner**: Platform Team  
**Approved By**: Engineering Director
