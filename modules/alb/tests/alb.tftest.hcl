mock_provider "aws" {
  mock_resource "aws_lb" {
    defaults = {
      arn      = "arn:aws:elasticloadbalancing:eu-west-1:123456789012:loadbalancer/app/test/0123456789abcdef"
      dns_name = "test-123.eu-west-1.elb.amazonaws.com"
    }
  }
  mock_resource "aws_wafv2_web_acl" {
    defaults = {
      arn = "arn:aws:wafv2:eu-west-1:123456789012:regional/webacl/test/00000000-0000-0000-0000-000000000000"
    }
  }
  mock_resource "aws_cloudwatch_log_group" {
    defaults = {
      arn = "arn:aws:logs:eu-west-1:123456789012:log-group:aws-waf-logs-test"
    }
  }
  mock_resource "aws_lb_target_group" {
    defaults = {
      arn = "arn:aws:elasticloadbalancing:eu-west-1:123456789012:targetgroup/test/0123456789abcdef"
    }
  }
}

variables {
  name              = "test"
  vpc_id            = "vpc-12345678"
  vpc_cidr_block    = "10.0.0.0/16"
  public_subnet_ids = ["subnet-aaaa1111", "subnet-bbbb2222"]
}

run "http_only_without_a_certificate" {
  command = apply

  assert {
    condition     = aws_lb_listener.http.default_action[0].type == "forward" && length(aws_lb_listener.https) == 0
    error_message = "without a certificate, port 80 should forward and no HTTPS listener should exist"
  }
  assert {
    condition     = keys(aws_vpc_security_group_ingress_rule.listeners) == ["80-0.0.0.0/0"]
    error_message = "only port 80 should be open without a certificate"
  }
  assert {
    condition     = output.url == "http://test-123.eu-west-1.elb.amazonaws.com"
    error_message = "the URL should use http"
  }
}

run "https_with_redirect_when_a_certificate_is_given" {
  command = apply

  variables {
    certificate_arn = "arn:aws:acm:eu-west-1:123456789012:certificate/00000000-0000-0000-0000-000000000000"
  }

  assert {
    condition     = aws_lb_listener.http.default_action[0].type == "redirect"
    error_message = "HTTP must redirect to HTTPS"
  }
  assert {
    condition     = aws_lb_listener.http.default_action[0].redirect[0].protocol == "HTTPS"
    error_message = "the redirect must target HTTPS"
  }
  assert {
    condition     = aws_lb_listener.https[0].ssl_policy == "ELBSecurityPolicy-TLS13-1-2-2021-06"
    error_message = "the HTTPS listener must use the TLS 1.3/1.2 policy"
  }
  assert {
    condition     = output.url == "https://test-123.eu-west-1.elb.amazonaws.com"
    error_message = "the URL should use https"
  }
}

run "egress_is_limited_to_the_vpc_and_target_port" {
  command = apply

  assert {
    condition = (
      aws_vpc_security_group_egress_rule.targets.cidr_ipv4 == "10.0.0.0/16"
      && aws_vpc_security_group_egress_rule.targets.from_port == 8000
    )
    error_message = "the load balancer may only reach the target port inside the VPC"
  }
  assert {
    condition     = aws_lb.this.drop_invalid_header_fields
    error_message = "invalid header fields must be dropped"
  }
}

run "waf_protects_the_load_balancer_by_default" {
  command = apply

  assert {
    condition     = length(aws_wafv2_web_acl_association.this) == 1
    error_message = "the web ACL must be associated with the load balancer"
  }
  assert {
    # Rules are a set in the provider schema, so compare names and priorities as a set.
    condition = (
      toset([for r in aws_wafv2_web_acl.this[0].rule : "${r.priority}:${r.name}"])
      == toset(["10:aws-common", "20:aws-known-bad-inputs", "25:aws-anonymous-ip", "30:rate-limit-per-ip"])
    )
    error_message = "expected the managed rule sets and the rate limit, with their priorities"
  }
  assert {
    condition = (
      aws_cloudwatch_log_group.waf[0].name == "aws-waf-logs-test"
      && length(aws_wafv2_web_acl_logging_configuration.this[0].redacted_fields) == 2
    )
    error_message = "WAF must log to an aws-waf-logs- group with credentials redacted"
  }
}

run "waf_can_be_disabled" {
  command = apply

  variables {
    enable_waf = false
  }

  assert {
    condition     = length(aws_wafv2_web_acl.this) == 0 && output.web_acl_arn == null
    error_message = "no web ACL should exist when WAF is disabled"
  }
}

run "needs_two_subnets" {
  command = plan

  variables {
    public_subnet_ids = ["subnet-aaaa1111"]
  }

  expect_failures = [var.public_subnet_ids]
}
