# Module: network

A VPC across two to four availability zones, with a public and a private subnet in each.

```text
                       VPC 10.0.0.0/16
   +----------------------------+----------------------------+
   | AZ a                       | AZ b                       |
   |  public  10.0.0.0/20  ---- internet gateway ---- public 10.0.16.0/20
   |     NAT gateway            |   (NAT gateway in per_az mode)
   |  private 10.0.128.0/20     |  private 10.0.144.0/20     |
   +----------------------------+----------------------------+
```

- **Public subnets** route to the internet gateway. Only load balancers and NAT gateways live there;
  `map_public_ip_on_launch` is off.
- **Private subnets** have no inbound route from the internet. Outbound traffic goes through NAT:
  `single` (one gateway, cheapest), `per_az` (one per zone, survives the loss of a zone) or `none`.
- **Zones are named explicitly.** Reading them from the account would let a newly opened zone
  slip into a later plan and move subnets.
- **VPC flow logs** (accepted and rejected traffic) go to CloudWatch through a role that can only
  write to that log group.
- **The default security group allows nothing**, so no resource can end up in it by accident.

```hcl
module "network" {
  source             = "../../modules/network"
  name               = "shop-prod"
  cidr_block         = "10.20.0.0/16"
  availability_zones = ["af-south-1a", "af-south-1b", "af-south-1c"]
  nat_gateway_mode   = "per_az"
}
```

<!-- BEGIN_TF_DOCS -->
## Inputs

| Name | Description | Type | Default | Required |
|---|---|---|---|---|
| `name` | Name prefix for every resource. | `string` |  | yes |
| `cidr_block` | VPC address range. A /16 leaves room for sixteen /20 subnets. | `string` | `"10.0.0.0/16"` | no |
| `availability_zones` | Availability zones to use, by name (2-4), e.g. ["af-south-1a", "af-south-1b"]. Two is the minimum for high availability. | `list(string)` |  | yes |
| `nat_gateway_mode` | none (no outbound internet), single (one shared NAT gateway, cheaper) or per_az (one per AZ, survives an AZ failure). | `string` | `"single"` | no |
| `flow_logs_retention_days` | How long CloudWatch keeps VPC flow logs. | `number` | `365` | no |
| `log_kms_key_arn` | Optional KMS key to encrypt the flow logs with a customer-managed key. | `string` | `null` | no |
| `tags` | Tags added to every resource. | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
|---|---|
| `vpc_id` | ID of the VPC. |
| `vpc_cidr_block` | Address range of the VPC. |
| `availability_zones` | Availability zones in use. |
| `public_subnet_ids` | Public subnets, one per AZ. |
| `private_subnet_ids` | Private subnets, one per AZ. |
| `nat_public_ips` | Public addresses that private workloads use for outbound traffic (useful for allow-lists). |
<!-- END_TF_DOCS -->
