# Design decisions

Short records of the choices that a reviewer is most likely to question, with the trade-off behind
each one.

## 1. Private subnets for the service, public subnets only for the load balancer

Tasks have no public IP addresses and their security group admits only the load balancer's security
group. The service can therefore not be reached except through the load balancer and WAF.
Outbound traffic (image pulls, AWS APIs) leaves through a NAT gateway.

## 2. One NAT gateway in dev, one per zone in production

A NAT gateway is billed by the hour and by the gigabyte, so dev uses `nat_gateway_mode = "single"`.
The cost is resilience: if the zone holding the NAT gateway fails, the other zone loses outbound
access. Production should use `per_az`, where each zone routes through its own gateway. A VPC with
no outbound need can use `none` (and VPC endpoints for AWS services).

## 3. Availability zones are named, not discovered

The `aws_availability_zones` data source returns whatever zones the account sees today. When AWS
opens a new zone, the list can change and a later plan would want to move subnets. Naming the zones
makes every plan deterministic. (Checkov rule CKV_AWS_394 enforces the same idea.)

## 4. TLS ends at the load balancer

HTTPS terminates at the load balancer with the TLS 1.3/1.2 policy; traffic to the tasks is HTTP
inside the VPC, allowed only from the load balancer's security group. End-to-end TLS would require a
certificate in every task; it is worth it when a compliance regime requires encryption inside the
VPC. Accepted Checkov finding: **CKV_AWS_378**.

## 5. HTTP is allowed only without a certificate

With a certificate, port 80 permanently redirects to HTTPS. Without one, port 80 forwards, so a
throwaway dev stack works without a domain. Accepted Checkov finding: **CKV_AWS_2**. Production
must pass `certificate_arn`.

## 6. Deletion protection is an input

Production sets `deletion_protection = true`; dev leaves it off so that `terraform destroy` works.
Accepted Checkov finding: **CKV_AWS_150**.

## 7. WAF: block known attacks, count anonymous IPs

The Common and Known Bad Inputs rule sets block; the Anonymous IP list only counts, because
legitimate API clients often run in clouds that the list treats as anonymous. Review the counts in
the WAF logs before switching it to block. A per-IP rate limit (2,000 requests per five minutes by
default) blocks floods from single addresses.

## 8. Two IAM roles per service

ECS uses the *execution role* to pull the image and write logs. The application uses the *task
role*, which starts with no permissions; access to, say, one S3 bucket is granted by passing a
policy for exactly that bucket. Keeping the two roles apart means a compromised application cannot
read the secrets ECS uses to start it.

## 9. State in S3 with native locking

Terraform 1.10 added S3-native state locking (`use_lockfile = true`), so no DynamoDB table is needed.
Bucket and key come from `backend.hcl` at `init` time, which keeps account details out of the
repository. State files are git-ignored because they can contain secrets.

## 10. Tests use a mocked provider

`terraform test` with `mock_provider "aws"` plans and "applies" against fake responses. It cannot
prove that AWS accepts a configuration (only a real apply can), but it does prove the module's own
logic: subnet arithmetic, which listener exists, which security group may talk to which, and that
invalid inputs are rejected. Because it needs no credentials, it runs on every pull request.

## Costs to watch

The fixed hourly costs are the NAT gateway, the load balancer and the WAF web ACL; Fargate is billed
per vCPU-hour and GB-hour of the running tasks. Estimate with the
[AWS Pricing Calculator](https://calculator.aws/) for your region, and destroy the dev stack when
not in use.

## References

- AWS Well-Architected Framework, [security pillar](https://docs.aws.amazon.com/wellarchitected/latest/security-pillar/welcome.html)
  and [reliability pillar](https://docs.aws.amazon.com/wellarchitected/latest/reliability-pillar/welcome.html)
- [NAT gateways](https://docs.aws.amazon.com/vpc/latest/userguide/vpc-nat-gateway.html) ·
  [ECS task IAM role](https://docs.aws.amazon.com/AmazonECS/latest/developerguide/task-iam-roles.html) ·
  [AWS WAF managed rule groups](https://docs.aws.amazon.com/waf/latest/developerguide/aws-managed-rule-groups-list.html)
- Terraform [S3 backend](https://developer.hashicorp.com/terraform/language/backend/s3) and
  [mock providers](https://developer.hashicorp.com/terraform/language/tests/mocking)
