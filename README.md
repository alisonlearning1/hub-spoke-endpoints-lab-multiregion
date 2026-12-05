# Multi-Region Hub-and-Spoke: One Singapore Hub, VPC Peering (Terraform)

Three private spoke VPCs in **Singapore, Tokyo and Ireland** reach SSM and S3
through ONE set of interface endpoints in a **Singapore hub VPC**. Spokes
connect with VPC peering (intra-region for Singapore, inter-region for Tokyo
and Ireland). No IGW, no NAT anywhere.

```
                     Singapore (ap-southeast-1) - HUB
               hub-vpc 10.0.0.0/16
               vpce-ssm / vpce-ec2messages / vpce-ssmmessages / vpce-s3
               S3 bucket, SSM hybrid activation
                 ^                    ^                     ^
        intra-region pcx     inter-region pcx      inter-region pcx
                 |                    |                     |
spoke1-vpc 10.10.0.0/16   spoke2-vpc 172.16.0.0/16   spoke3-vpc 192.168.0.0/16
Singapore                 Tokyo                      Ireland
private-instance01        private-instance02         private-instance03
SSM node: i-xxxx          SSM node: mi-xxxx          SSM node: mi-xxxx
```

## How each piece crosses regions

| Piece | How it works across regions |
| --- | --- |
| Network | Inter-region VPC peering; interface endpoints are reachable over it |
| Peering accept | Requested in the spoke region, accepted in Singapore (`aws_vpc_peering_connection_accepter`) |
| DNS | Route 53 PHZs are global; each `*.ap-southeast-1.amazonaws.com` zone is associated with all 3 spoke VPCs |
| SSM | Tokyo/Ireland agents would call their OWN region's SSM. User data re-registers them with Singapore SSM via a **hybrid activation**, so they show as `mi-...` nodes in Singapore |
| S3 | Bucket is in Singapore; `aws s3 ... --region ap-southeast-1` resolves to the hub endpoint from any spoke |
| IAM | Global: one EC2 role + one hybrid role |

## Files

| File | What it builds |
| --- | --- |
| `versions.tf` | 4 provider configs: hub (default), `aws.spoke1`, `aws.spoke2`, `aws.spoke3` |
| `variables.tf` | Hub region/CIDR, the 3 spokes (region, CIDR, AZ, IP), endpoint list |
| `hub.tf` | Hub VPC, subnets, route table, endpoint SG, 4 interface endpoints |
| `peering.tf` | Hub-side accepters + hub return routes |
| `dns.tf` | 4 PHZs associated cross-region with all spokes, alias records |
| `iam_s3_ssm.tf` | Bucket + object + endpoint lock, EC2 role, hybrid role, SSM activation |
| `spokes.tf` | 3 calls of `modules/spoke`, one per region/provider |
| `modules/spoke/` | Spoke VPC, subnet, peering request, route, SG, instance (+ hybrid user data) |
| `outputs.tf` | IDs, SSM check command, test commands |

Why a module instead of `for_each`: Terraform cannot choose a provider
(region) per `for_each` item, so each region needs its own provider alias
and its own module block. The module keeps those three blocks short.

## Run

```bash
aws sts get-caller-identity
terraform init
terraform fmt -check -recursive && terraform validate
terraform plan -out tfplan
terraform apply tfplan          # ~5-8 min
```

## Verify (wait 5 minutes after apply)

```bash
$(terraform output -raw check_ssm_nodes)
```

Expect 3 rows in **Singapore**, all `Online`: one `i-...` (spoke1) and two
`mi-...` (Tokyo, Ireland; `IPAddress` 172.16.1.201 and 192.168.1.201).

Connect:
- spoke1: EC2 console (Singapore) -> Connect -> Session Manager
- spoke2/3: Systems Manager (Singapore) -> Fleet Manager -> select the
  `mi-...` node -> Node actions -> Start terminal session

Inside each session run `terraform output -raw test_commands`. Every name
must resolve to 10.0.1.x / 10.0.2.x and the `cp` must print the hello line.

If a Tokyo/Ireland node is missing, open the EC2 console in that region ->
instance -> Actions -> Monitor and troubleshoot -> Get system log, and look
for `SSM hybrid registration OK`.

## Destroy

```bash
terraform destroy
```

Hybrid nodes stay listed in Singapore Fleet Manager as `ConnectionLost`
after destroy. Remove them:

```bash
for id in $(aws ssm describe-instance-information --region ap-southeast-1 \
  --query "InstanceInformationList[?starts_with(InstanceId,'mi-')].InstanceId" --output text); do
  aws ssm deregister-managed-instance --instance-id "$id" --region ap-southeast-1
done
```

## Cost and trade-offs (approximate)

- Endpoints: 4 x 2 AZs in Singapore only.
- Peering: no hourly charge; inter-region data transfer is billed per GB.
- Session Manager on hybrid (`mi-`) nodes is billed pay-as-you-go.
- Latency Ireland -> Singapore is high (~160 ms+); fine for SSM/S3 control
  traffic, not for heavy data.
- Remote spokes can reach only **Singapore** services privately (their own
  region's S3, ECR, etc. would need local endpoints).
- At larger scale, use one hub per region instead.

## Notes

- The activation expires after 24 h (AWS default). Instances register at
  first boot; if you rebuild them later, `terraform apply -replace=aws_ssm_activation.remote_spokes` first.
- The activation code is in the remote instances' user data. Fine for a lab;
  in production pass it through Secrets Manager or SSM Parameter Store.
- Validate before applying: this code has not been run against a live
  account by its author.
