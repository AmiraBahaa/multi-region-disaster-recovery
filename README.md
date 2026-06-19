# Multi-Region Disaster Recovery

Warm Standby DR setup across two AWS regions (us-east-1 primary, eu-west-1 secondary). Route 53 health checks detect primary failure and flip DNS automatically. The secondary runs minimal capacity and scales up during failover.

## DR Strategy: Warm Standby

| Strategy | RTO | RPO | Cost |
|----------|-----|-----|------|
| Backup & Restore | Hours | Hours | Low |
| Pilot Light | ~30 min | Minutes | Medium |
| **Warm Standby** ← this | ~5 min | <1 sec | Medium-High |
| Multi-Site Active-Active | Near zero | Near zero | High |

Warm Standby was chosen because it balances cost with a recovery time acceptable for most production workloads.

## Architecture

```
                          Route 53
                         (failover)
                        /          \
               Primary             Secondary
              us-east-1            eu-west-1
                ALB                  ALB
                ASG                  ASG
            (2-6 instances)      (1 warm, scales to 6)
                  |                    |
            Aurora Primary       Aurora Secondary
            (writer + 2          (read replica,
             read replicas)       sub-1s replication)
                  |
            Aurora Global Database
                  |
            S3 Cross-Region Replication
            DynamoDB Global Tables
            AWS Backup (daily, cross-region copy)
```

## Key AWS Services

| Service | Purpose |
|---------|---------|
| Route 53 | Failover routing + health checks |
| Aurora Global Database | Sub-1 second RPO across regions |
| S3 Cross-Region Replication | User data replicated automatically |
| DynamoDB Global Tables | Active-active session store |
| ASG (warm standby) | Secondary runs 1 instance, scales to 6 on failover |
| AWS Backup | Daily backups with cross-region copy |
| EventBridge + SNS | Alert on health check failure |

## Failover Flow

1. Primary ALB health check fails 3 consecutive times
2. Route 53 marks primary UNHEALTHY
3. DNS flips to secondary ALB (TTL: 30s)
4. EventBridge fires → SNS alert sent to on-call
5. Secondary ASG scales up (from 1 → desired capacity)
6. Aurora Global DB promoted to standalone in eu-west-1 if needed

**RTO**: ~5 minutes (DNS propagation + ASG scale-up)
**RPO**: <1 second (Aurora Global replication lag)

## Setup

```bash
cd terraform
cp terraform.tfvars.example terraform.tfvars
# edit terraform.tfvars with your domain and settings

terraform init
terraform plan
terraform apply
```

Route 53 requires a real hosted zone. Update `domain_name` in tfvars to match your domain.
