# Module: ecs-service

A container service on ECS Fargate, in private subnets, reachable only through the load balancer.

- **Least-privilege IAM.** The *execution role* lets ECS pull the image and write logs (AWS managed
  `AmazonECSTaskExecutionRolePolicy`). The *task role* is what the application's code may do, and
  it has **no permissions** unless a policy is passed in `task_policy_json`.
- **Hardened container:** non-root user (refused at plan time if root), read-only root filesystem
  with a scratch volume for `/tmp`, all Linux capabilities dropped, an init process to reap zombies.
- **Network:** no public IPs; the security group admits only the load balancer's security group on
  the container port, and allows HTTPS out (image pulls and AWS APIs through NAT).
- **Safe deployments:** rolling updates keep 100% healthy capacity, and the deployment circuit
  breaker rolls back automatically when new tasks fail their health checks.
- **Autoscaling:** target tracking on average CPU between `min_capacity` and `max_capacity`;
  Terraform ignores `desired_count` after creation so it does not fight the autoscaler.
- **Logs:** CloudWatch log group with retention, optionally encrypted with a customer-managed key;
  Container Insights enabled on the cluster.

<!-- BEGIN_TF_DOCS -->
## Inputs

| Name | Description | Type | Default | Required |
|---|---|---|---|---|
| `name` | Service name, used for the cluster, roles, log group and container. | `string` |  | yes |
| `vpc_id` | VPC of the service. | `string` |  | yes |
| `private_subnet_ids` | Private subnets for the tasks (no public IPs). | `list(string)` |  | yes |
| `alb_security_group_id` | Security group of the load balancer; only it may reach the container port. | `string` |  | yes |
| `target_group_arn` | Load balancer target group to register tasks in. | `string` |  | yes |
| `container_image` | Image reference, ideally pinned by digest (repository@sha256:...). | `string` |  | yes |
| `container_port` | Port the container listens on. | `number` | `8000` | no |
| `container_user` | UID:GID the container runs as. Must not be root. | `string` | `"10001:10001"` | no |
| `environment` | Plain environment variables. Secrets belong in Secrets Manager, not here. | `map(string)` | `{}` | no |
| `cpu` | Fargate CPU units (256 = 0.25 vCPU). | `number` | `256` | no |
| `memory` | Fargate memory in MiB; must be a valid pairing with cpu. | `number` | `512` | no |
| `cpu_architecture` | X86_64 or ARM64 (Graviton, usually cheaper per vCPU). | `string` | `"X86_64"` | no |
| `min_capacity` | Minimum number of tasks; two or more spreads them over AZs. | `number` | `2` | no |
| `max_capacity` | Maximum number of tasks autoscaling may run. | `number` | `6` | no |
| `cpu_target_percent` | Average CPU utilisation that autoscaling aims for. | `number` | `60` | no |
| `task_policy_json` | Optional IAM policy for the application itself (task role). Default: no permissions. | `string` | `null` | no |
| `log_retention_days` | How long CloudWatch keeps container logs. | `number` | `365` | no |
| `log_kms_key_arn` | Optional KMS key to encrypt container logs with a customer-managed key. | `string` | `null` | no |
| `tags` | Tags added to every resource. | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
|---|---|
| `cluster_name` | ECS cluster name. |
| `service_name` | ECS service name. |
| `security_group_id` | Security group of the tasks. |
| `task_role_arn` | Role the application code runs with. |
| `log_group_name` | CloudWatch log group of the containers. |
<!-- END_TF_DOCS -->
