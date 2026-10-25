variable "name" {
  description = "Service name, used for the cluster, roles, log group and container."
  type        = string
}

variable "vpc_id" {
  description = "VPC of the service."
  type        = string
}

variable "private_subnet_ids" {
  description = "Private subnets for the tasks (no public IPs)."
  type        = list(string)
}

variable "alb_security_group_id" {
  description = "Security group of the load balancer; only it may reach the container port."
  type        = string
}

variable "target_group_arn" {
  description = "Load balancer target group to register tasks in."
  type        = string
}

variable "container_image" {
  description = "Image reference, ideally pinned by digest (repository@sha256:...)."
  type        = string
}

variable "container_port" {
  description = "Port the container listens on."
  type        = number
  default     = 8000
}

variable "container_user" {
  description = "UID:GID the container runs as. Must not be root."
  type        = string
  default     = "10001:10001"

  validation {
    condition     = !startswith(var.container_user, "0") && var.container_user != "root"
    error_message = "The container must not run as root."
  }
}

variable "environment" {
  description = "Plain environment variables. Secrets belong in Secrets Manager, not here."
  type        = map(string)
  default     = {}
}

variable "cpu" {
  description = "Fargate CPU units (256 = 0.25 vCPU)."
  type        = number
  default     = 256
}

variable "memory" {
  description = "Fargate memory in MiB; must be a valid pairing with cpu."
  type        = number
  default     = 512
}

variable "cpu_architecture" {
  description = "X86_64 or ARM64 (Graviton, usually cheaper per vCPU)."
  type        = string
  default     = "X86_64"

  validation {
    condition     = contains(["X86_64", "ARM64"], var.cpu_architecture)
    error_message = "cpu_architecture must be X86_64 or ARM64."
  }
}

variable "min_capacity" {
  description = "Minimum number of tasks; two or more spreads them over AZs."
  type        = number
  default     = 2
}

variable "max_capacity" {
  description = "Maximum number of tasks autoscaling may run."
  type        = number
  default     = 6

  validation {
    condition     = var.max_capacity >= 1
    error_message = "max_capacity must be at least 1."
  }
}

variable "cpu_target_percent" {
  description = "Average CPU utilisation that autoscaling aims for."
  type        = number
  default     = 60
}

variable "task_policy_json" {
  description = "Optional IAM policy for the application itself (task role). Default: no permissions."
  type        = string
  default     = null
}

variable "log_retention_days" {
  description = "How long CloudWatch keeps container logs."
  type        = number
  default     = 365
}

variable "log_kms_key_arn" {
  description = "Optional KMS key to encrypt container logs with a customer-managed key."
  type        = string
  default     = null
}

variable "tags" {
  description = "Tags added to every resource."
  type        = map(string)
  default     = {}
}
