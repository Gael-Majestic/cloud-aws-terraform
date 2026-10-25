output "url" {
  description = "Where the service answers."
  value       = module.alb.url
}

output "cluster_name" {
  description = "ECS cluster, for `aws ecs` commands."
  value       = module.service.cluster_name
}

output "log_group" {
  description = "Container logs: aws logs tail <name> --follow"
  value       = module.service.log_group_name
}

output "nat_public_ips" {
  description = "Outbound addresses of the service, for partners' allow-lists."
  value       = module.network.nat_public_ips
}
