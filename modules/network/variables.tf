variable "name" {
  description = "Name prefix for every resource."
  type        = string
}

variable "cidr_block" {
  description = "VPC address range. A /16 leaves room for sixteen /20 subnets."
  type        = string
  default     = "10.0.0.0/16"

  validation {
    condition     = can(cidrhost(var.cidr_block, 0)) && tonumber(split("/", var.cidr_block)[1]) <= 20
    error_message = "cidr_block must be a valid IPv4 CIDR block of /20 or larger."
  }
}

variable "availability_zones" {
  description = "Availability zones to use, by name (2-4), e.g. [\"af-south-1a\", \"af-south-1b\"]. Two is the minimum for high availability."
  type        = list(string)

  validation {
    condition     = length(var.availability_zones) >= 2 && length(var.availability_zones) <= 4 && length(distinct(var.availability_zones)) == length(var.availability_zones)
    error_message = "Give between 2 and 4 distinct availability zones."
  }
}

variable "nat_gateway_mode" {
  description = "none (no outbound internet), single (one shared NAT gateway, cheaper) or per_az (one per AZ, survives an AZ failure)."
  type        = string
  default     = "single"

  validation {
    condition     = contains(["none", "single", "per_az"], var.nat_gateway_mode)
    error_message = "nat_gateway_mode must be none, single or per_az."
  }
}

variable "flow_logs_retention_days" {
  description = "How long CloudWatch keeps VPC flow logs."
  type        = number
  default     = 365
}

variable "log_kms_key_arn" {
  description = "Optional KMS key to encrypt the flow logs with a customer-managed key."
  type        = string
  default     = null
}

variable "tags" {
  description = "Tags added to every resource."
  type        = map(string)
  default     = {}
}
