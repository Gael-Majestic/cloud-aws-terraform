# The dev environment: the three modules wired together.
#
#   internet -> ALB (public subnets) -> ECS Fargate tasks (private subnets) -> NAT -> internet
#
# Defaults keep the cost low: one shared NAT gateway, two small tasks, HTTP unless a certificate
# is supplied. Production would use nat_gateway_mode = "per_az", a certificate and deletion
# protection.

provider "aws" {
  region = var.region

  default_tags {
    tags = {
      Project     = "cloud-aws-terraform"
      Environment = "dev"
      ManagedBy   = "terraform"
    }
  }
}

module "network" {
  source = "../../modules/network"

  name               = "${var.name}-dev"
  cidr_block         = "10.20.0.0/16"
  availability_zones = ["${var.region}a", "${var.region}b"]
  nat_gateway_mode   = "single"
}

module "alb" {
  source = "../../modules/alb"

  name              = "${var.name}-dev"
  vpc_id            = module.network.vpc_id
  vpc_cidr_block    = module.network.vpc_cidr_block
  public_subnet_ids = module.network.public_subnet_ids
  target_port       = var.container_port
  health_check_path = var.health_check_path
  certificate_arn   = var.certificate_arn
}

module "service" {
  source = "../../modules/ecs-service"

  name                  = "${var.name}-dev"
  vpc_id                = module.network.vpc_id
  private_subnet_ids    = module.network.private_subnet_ids
  alb_security_group_id = module.alb.security_group_id
  target_group_arn      = module.alb.target_group_arn
  container_image       = var.container_image
  container_port        = var.container_port
  min_capacity          = 2
  max_capacity          = 4
  environment = {
    BASE_URL  = module.alb.url
    LOG_LEVEL = "info"
  }
}
