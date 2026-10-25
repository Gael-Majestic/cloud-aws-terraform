# Cloud on AWS with Terraform

[![CI](https://github.com/Gael-Majestic/cloud-aws-terraform/actions/workflows/ci.yml/badge.svg)](https://github.com/Gael-Majestic/cloud-aws-terraform/actions/workflows/ci.yml)
![Terraform](https://img.shields.io/badge/terraform-%E2%89%A5%201.10-7B42BC)
![AWS provider](https://img.shields.io/badge/aws%20provider-6.x-FF9900)

Reusable Terraform modules for running a containerised web service on AWS, following the AWS
Well-Architected Framework: a multi-AZ **network**, an **Application Load Balancer with AWS WAF**,
and an **ECS Fargate service** with least-privilege IAM, plus a `dev` environment that wires them
together.

Every module is tested with **`terraform test` against a mocked AWS provider**, so CI verifies the
behaviour (routing, security-group rules, TLS policy, container hardening, rollback settings)
**without an AWS account, credentials or cost**. Checkov scans the code and must report no failures.

```text
                 Internet
                     |
            +--------+---------+
            |  AWS WAF         |  managed rule sets, per-IP rate limit, logging
            |  ALB (HTTPS)     |  public subnets, AZ a and AZ b
            +--------+---------+
                     | only the ALB's security group, on the container port
            +--------+---------+
            |  ECS Fargate     |  private subnets, no public IPs,
            |  service (2-4)   |  non-root, read-only containers, autoscaling on CPU
            +--------+---------+
                     | HTTPS out only
               NAT gateway  ->  Internet (image pulls, AWS APIs)

   VPC flow logs, container logs and WAF logs -> CloudWatch
```

## Modules

| Module | What it builds | Tests |
|---|---|---|
| [`network`](modules/network) | VPC, public and private subnets per AZ, NAT (none / single / per-AZ), flow logs, deny-all default security group | 6 |
| [`alb`](modules/alb) | load balancer, HTTPS with TLS 1.3/1.2 and HTTP redirect, target group, AWS WAF with logging | 6 |
| [`ecs-service`](modules/ecs-service) | ECS cluster, Fargate task and service, IAM roles, autoscaling, logs | 5 |
| [`environments/dev`](environments/dev) | the three modules composed, S3 backend with native locking | 1 |

Each module README has its inputs and outputs, generated from the code by
[`scripts/gen_docs.py`](scripts/gen_docs.py) and checked in CI.

## Run the checks locally

```bash
git clone https://github.com/Gael-Majestic/cloud-aws-terraform.git
cd cloud-aws-terraform
terraform fmt -recursive -check
cd modules/network && terraform init -backend=false && terraform test   # repeat for each module
cd ../../environments/dev && terraform init -backend=false && terraform test
pip install checkov && checkov -d . --framework terraform               # from the repository root
```

## Deploy (optional, costs money)

```bash
cd environments/dev
cp backend.hcl.example backend.hcl     # your own state bucket
terraform init -backend-config=backend.hcl
terraform plan -out=dev.tfplan
terraform apply dev.tfplan
terraform destroy                      # when finished: NAT gateway, ALB and WAF bill by the hour
```

The default image is the `shortlink` service built and scanned by
[devops-delivery-pipeline](https://github.com/Gael-Majestic/devops-delivery-pipeline).

## CI

| Job | Checks |
|---|---|
| fmt | `terraform fmt`, and that the module READMEs match the code |
| validate and test | `terraform validate` and `terraform test` in each module and environment |
| tflint | Terraform recommended rules, AWS ruleset, documented variables and outputs, naming |
| checkov | security and compliance scan; fails on any finding |

All third-party actions are pinned to commit SHAs, and Dependabot updates them and the providers.

## Design decisions

Why one NAT gateway in dev, why zones are named explicitly, why HTTP behind the load balancer is
acceptable, and the three accepted Checkov findings: [docs/decisions.md](docs/decisions.md).

## References

- AWS Well-Architected Framework: <https://docs.aws.amazon.com/wellarchitected/latest/framework/welcome.html>
- Amazon VPC: [subnets](https://docs.aws.amazon.com/vpc/latest/userguide/configure-subnets.html),
  [NAT gateways](https://docs.aws.amazon.com/vpc/latest/userguide/vpc-nat-gateway.html),
  [flow logs](https://docs.aws.amazon.com/vpc/latest/userguide/flow-logs.html)
- Elastic Load Balancing: [security policies](https://docs.aws.amazon.com/elasticloadbalancing/latest/application/describe-ssl-policies.html),
  [HTTPS listeners](https://docs.aws.amazon.com/elasticloadbalancing/latest/application/create-https-listener.html)
- AWS WAF: [managed rule groups](https://docs.aws.amazon.com/waf/latest/developerguide/aws-managed-rule-groups-list.html),
  [rate-based rules](https://docs.aws.amazon.com/waf/latest/developerguide/waf-rule-statement-type-rate-based.html),
  [logging](https://docs.aws.amazon.com/waf/latest/developerguide/logging.html)
- Amazon ECS: [best practices](https://docs.aws.amazon.com/AmazonECS/latest/bestpracticesguide/intro.html),
  [task execution role](https://docs.aws.amazon.com/AmazonECS/latest/developerguide/task_execution_IAM_role.html),
  [deployment circuit breaker](https://docs.aws.amazon.com/AmazonECS/latest/developerguide/deployment-circuit-breaker.html)
- IAM [security best practices](https://docs.aws.amazon.com/IAM/latest/UserGuide/best-practices.html)
- Terraform: [tests](https://developer.hashicorp.com/terraform/language/tests),
  [mocks](https://developer.hashicorp.com/terraform/language/tests/mocking),
  [S3 backend](https://developer.hashicorp.com/terraform/language/backend/s3),
  [dependency lock file](https://developer.hashicorp.com/terraform/language/files/dependency-lock),
  [AWS provider](https://registry.terraform.io/providers/hashicorp/aws/latest/docs)
- [TFLint](https://github.com/terraform-linters/tflint) · [Checkov](https://www.checkov.io/)

## How this was built

Written with the help of Claude Code (Anthropic's AI coding assistant). I reviewed the code, ran the
tests and scans, and can explain each design choice.

## Licence

[MIT](LICENSE) © 2026 Kalala Gaël Kapia
