# Module: alb

An internet-facing Application Load Balancer with AWS WAF in front of it.

- **HTTPS when a certificate is given:** port 443 uses the TLS 1.3/1.2 policy
  `ELBSecurityPolicy-TLS13-1-2-2021-06`, and port 80 answers with a permanent redirect to HTTPS.
  Without a certificate (disposable dev only) port 80 forwards.
- **Narrow security group:** clients reach ports 80/443 only; the load balancer itself may only send
  traffic to the target port, inside the VPC.
- **`drop_invalid_header_fields`** rejects requests with malformed headers, a defence against
  request smuggling.
- **AWS WAF** (on by default): the AWS managed *Common* and *Known Bad Inputs* rule sets (the
  latter covers Log4Shell exploitation attempts), the *Anonymous IP* list in count mode, and a
  per-IP rate limit. WAF logs go to CloudWatch with the `Authorization` and `Cookie` headers
  redacted.
- **Target group of type `ip`**, as Fargate requires, with a health check on `/healthz`.

Two Checkov findings are accepted on purpose and explained next to the resources: HTTP to the
targets (TLS ends at the load balancer, inside the VPC) and HTTP on port 80 for certificate-less
dev. Deletion protection is an input, off for dev and on for production.

<!-- BEGIN_TF_DOCS -->
## Inputs

| Name | Description | Type | Default | Required |
|---|---|---|---|---|
| `name` | Name of the load balancer and its target group (at most 32 characters). | `string` |  | yes |
| `vpc_id` | VPC of the load balancer. | `string` |  | yes |
| `vpc_cidr_block` | VPC range; the load balancer may only send traffic inside it. | `string` |  | yes |
| `public_subnet_ids` | Public subnets in at least two AZs. | `list(string)` |  | yes |
| `target_port` | Port the targets listen on. | `number` | `8000` | no |
| `health_check_path` | Path the load balancer polls; a target must answer 200 to receive traffic. | `string` | `"/healthz"` | no |
| `certificate_arn` | ACM certificate. When set, HTTPS is served and HTTP redirects to it. | `string` | `null` | no |
| `ssl_policy` | TLS negotiation policy for the HTTPS listener (TLS 1.3, with TLS 1.2 for older clients). | `string` | `"ELBSecurityPolicy-TLS13-1-2-2021-06"` | no |
| `ingress_cidrs` | Client ranges allowed to reach the listeners. | `list(string)` | `["0.0.0.0/0"]` | no |
| `access_logs_bucket` | Optional S3 bucket for access logs (the bucket policy must allow the ELB service). | `string` | `null` | no |
| `enable_waf` | Put AWS WAF (managed rule sets and per-IP rate limiting) in front of the load balancer. | `bool` | `true` | no |
| `waf_rate_limit` | Requests allowed per client IP in any five-minute window before WAF blocks it. | `number` | `2000` | no |
| `waf_log_retention_days` | How long CloudWatch keeps WAF logs. | `number` | `365` | no |
| `log_kms_key_arn` | Optional KMS key to encrypt WAF logs with a customer-managed key. | `string` | `null` | no |
| `deletion_protection` | Prevent accidental deletion. Enable for production. | `bool` | `false` | no |
| `tags` | Tags added to every resource. | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
|---|---|
| `dns_name` | Public DNS name of the load balancer. |
| `url` | Base URL of the service. |
| `arn` | ARN of the load balancer. |
| `target_group_arn` | Target group that the service registers its tasks in. |
| `security_group_id` | Security group of the load balancer; targets allow traffic from it. |
| `web_acl_arn` | ARN of the WAF web ACL, or null when WAF is disabled. |
<!-- END_TF_DOCS -->
