mock_provider "aws" {
  mock_data "aws_region" {
    defaults = {
      region = "eu-west-1"
    }
  }
  mock_resource "aws_iam_role" {
    defaults = {
      arn = "arn:aws:iam::123456789012:role/mock"
    }
  }
  mock_resource "aws_ecs_cluster" {
    defaults = {
      arn = "arn:aws:ecs:eu-west-1:123456789012:cluster/test"
    }
  }
  mock_resource "aws_ecs_task_definition" {
    defaults = {
      arn = "arn:aws:ecs:eu-west-1:123456789012:task-definition/test:1"
    }
  }
}

variables {
  name                  = "shortlink"
  vpc_id                = "vpc-12345678"
  private_subnet_ids    = ["subnet-aaaa1111", "subnet-bbbb2222"]
  alb_security_group_id = "sg-0alb0000000000000"
  target_group_arn      = "arn:aws:elasticloadbalancing:eu-west-1:123456789012:targetgroup/test/0123456789abcdef"
  container_image       = "ghcr.io/example/shortlink:1.0.0"
  environment           = { LOG_LEVEL = "info", BASE_URL = "https://short.example" }
}

run "service_is_private_and_only_reachable_from_the_load_balancer" {
  command = apply

  assert {
    condition     = aws_ecs_service.this.network_configuration[0].assign_public_ip == false
    error_message = "tasks must not get public IP addresses"
  }
  assert {
    condition = (
      aws_vpc_security_group_ingress_rule.from_alb.referenced_security_group_id == "sg-0alb0000000000000"
      && aws_vpc_security_group_ingress_rule.from_alb.from_port == 8000
      && aws_vpc_security_group_ingress_rule.from_alb.cidr_ipv4 == null
    )
    error_message = "only the load balancer's security group may reach the container port"
  }
}

run "container_is_hardened" {
  command = apply

  assert {
    condition     = jsondecode(aws_ecs_task_definition.this.container_definitions)[0].readonlyRootFilesystem
    error_message = "the root filesystem must be read-only"
  }
  assert {
    condition     = jsondecode(aws_ecs_task_definition.this.container_definitions)[0].user == "10001:10001"
    error_message = "the container must run as a non-root user"
  }
  assert {
    condition     = jsondecode(aws_ecs_task_definition.this.container_definitions)[0].linuxParameters.capabilities.drop == ["ALL"]
    error_message = "all Linux capabilities must be dropped"
  }
  assert {
    condition = (
      jsondecode(aws_ecs_task_definition.this.container_definitions)[0].environment
      == [{ name = "BASE_URL", value = "https://short.example" }, { name = "LOG_LEVEL", value = "info" }]
    )
    error_message = "environment variables must be rendered in a stable, sorted order"
  }
}

run "deployments_roll_back_and_keep_capacity" {
  command = apply

  assert {
    condition     = aws_ecs_service.this.deployment_circuit_breaker[0].rollback
    error_message = "failed deployments must roll back automatically"
  }
  assert {
    condition     = aws_ecs_service.this.deployment_minimum_healthy_percent == 100
    error_message = "a deployment must not reduce healthy capacity"
  }
  assert {
    condition     = aws_appautoscaling_target.this.min_capacity == 2 && aws_appautoscaling_target.this.max_capacity == 6
    error_message = "autoscaling bounds are wrong"
  }
}

run "task_role_has_no_permissions_by_default" {
  command = apply

  assert {
    condition     = length(aws_iam_role_policy.task) == 0
    error_message = "the application role must start with no permissions"
  }
}

run "refuses_to_run_as_root" {
  command = plan

  variables {
    container_user = "0:0"
  }

  expect_failures = [var.container_user]
}
