variable "name" {
  description = "Name of the load balancer and its target group (at most 32 characters)."
  type        = string

  validation {
    condition     = length(var.name) <= 32
    error_message = "AWS limits load balancer and target group names to 32 characters."
  }
}

variable "vpc_id" {
  description = "VPC of the load balancer."
  type        = string
}

variable "vpc_cidr_block" {
  description = "VPC range; the load balancer may only send traffic inside it."
  type        = string
}

variable "public_subnet_ids" {
  description = "Public subnets in at least two AZs."
  type        = list(string)

  validation {
    condition     = length(var.public_subnet_ids) >= 2
    error_message = "An Application Load Balancer needs subnets in at least two availability zones."
  }
}

variable "target_port" {
  description = "Port the targets listen on."
  type        = number
  default     = 8000
}

variable "health_check_path" {
  description = "Path the load balancer polls; a target must answer 200 to receive traffic."
  type        = string
  default     = "/healthz"
}

variable "certificate_arn" {
  description = "ACM certificate. When set, HTTPS is served and HTTP redirects to it."
  type        = string
  default     = null
}

variable "ssl_policy" {
  description = "TLS negotiation policy for the HTTPS listener (TLS 1.3, with TLS 1.2 for older clients)."
  type        = string
  default     = "ELBSecurityPolicy-TLS13-1-2-2021-06"
}

variable "ingress_cidrs" {
  description = "Client ranges allowed to reach the listeners."
  type        = list(string)
  default     = ["0.0.0.0/0"]
}

variable "access_logs_bucket" {
  description = "Optional S3 bucket for access logs (the bucket policy must allow the ELB service)."
  type        = string
  default     = null
}

variable "enable_waf" {
  description = "Put AWS WAF (managed rule sets and per-IP rate limiting) in front of the load balancer."
  type        = bool
  default     = true
}

variable "waf_rate_limit" {
  description = "Requests allowed per client IP in any five-minute window before WAF blocks it."
  type        = number
  default     = 2000

  validation {
    condition     = var.waf_rate_limit >= 10
    error_message = "AWS WAF rate-based rules need a limit of at least 10."
  }
}

variable "waf_log_retention_days" {
  description = "How long CloudWatch keeps WAF logs."
  type        = number
  default     = 365
}

variable "log_kms_key_arn" {
  description = "Optional KMS key to encrypt WAF logs with a customer-managed key."
  type        = string
  default     = null
}

variable "deletion_protection" {
  description = "Prevent accidental deletion. Enable for production."
  type        = bool
  default     = false
}

variable "tags" {
  description = "Tags added to every resource."
  type        = map(string)
  default     = {}
}
