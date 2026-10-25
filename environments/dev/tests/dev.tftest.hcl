# Integration test of the whole environment, with a mocked AWS provider.

mock_provider "aws" {
  mock_data "aws_region" {
    defaults = {
      region = "af-south-1"
    }
  }
  mock_resource "aws_iam_role" {
    defaults = {
      arn = "arn:aws:iam::123456789012:role/mock"
    }
  }
  mock_resource "aws_cloudwatch_log_group" {
    defaults = {
      arn = "arn:aws:logs:af-south-1:123456789012:log-group:mock"
    }
  }
  mock_resource "aws_lb" {
    defaults = {
      arn      = "arn:aws:elasticloadbalancing:af-south-1:123456789012:loadbalancer/app/test/0123456789abcdef"
      dns_name = "shortlink-dev-123.af-south-1.elb.amazonaws.com"
    }
  }
  mock_resource "aws_wafv2_web_acl" {
    defaults = {
      arn = "arn:aws:wafv2:af-south-1:123456789012:regional/webacl/shortlink-dev/00000000-0000-0000-0000-000000000000"
    }
  }
  mock_resource "aws_lb_target_group" {
    defaults = {
      arn = "arn:aws:elasticloadbalancing:af-south-1:123456789012:targetgroup/test/0123456789abcdef"
    }
  }
  mock_resource "aws_ecs_cluster" {
    defaults = {
      arn = "arn:aws:ecs:af-south-1:123456789012:cluster/shortlink-dev"
    }
  }
  mock_resource "aws_ecs_task_definition" {
    defaults = {
      arn = "arn:aws:ecs:af-south-1:123456789012:task-definition/shortlink-dev:1"
    }
  }
}

run "environment_wires_the_modules_together" {
  command = apply

  assert {
    condition     = output.url == "http://shortlink-dev-123.af-south-1.elb.amazonaws.com"
    error_message = "the service URL should come from the load balancer"
  }
  assert {
    condition     = length(module.network.private_subnet_ids) == 2
    error_message = "the dev environment should span two AZs"
  }
  assert {
    condition     = length(module.alb.web_acl_arn) > 0
    error_message = "the load balancer should be protected by WAF"
  }
  assert {
    condition     = length(output.nat_public_ips) == 1
    error_message = "dev should use one shared NAT gateway to keep costs down"
  }
}
