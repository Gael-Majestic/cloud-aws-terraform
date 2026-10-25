variable "region" {
  description = "AWS region."
  type        = string
  default     = "af-south-1" # Cape Town
}

variable "name" {
  description = "Base name of the application."
  type        = string
  default     = "shortlink"
}

variable "container_image" {
  description = "Image to run. Defaults to the shortlink service built by the devops-delivery-pipeline repository."
  type        = string
  default     = "ghcr.io/gael-majestic/shortlink:main"
}

variable "container_port" {
  description = "Port the container listens on."
  type        = number
  default     = 8000
}

variable "health_check_path" {
  description = "Health endpoint of the service."
  type        = string
  default     = "/healthz"
}

variable "certificate_arn" {
  description = "ACM certificate for HTTPS. Leave null for an HTTP-only dev environment."
  type        = string
  default     = null
}
