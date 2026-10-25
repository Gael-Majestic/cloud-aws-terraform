# terraform test, with a mocked AWS provider: no AWS account or credentials are needed.

mock_provider "aws" {
  # The provider still validates ARN formats, so mocked ARNs must look real.
  mock_resource "aws_iam_role" {
    defaults = {
      arn = "arn:aws:iam::123456789012:role/mock"
    }
  }
  mock_resource "aws_cloudwatch_log_group" {
    defaults = {
      arn = "arn:aws:logs:eu-west-1:123456789012:log-group:mock"
    }
  }
}

variables {
  name               = "test"
  availability_zones = ["eu-west-1a", "eu-west-1b"]
}

run "two_azs_with_one_shared_nat" {
  command = apply

  assert {
    condition     = length(aws_subnet.public) == 2 && length(aws_subnet.private) == 2
    error_message = "expected one public and one private subnet per AZ"
  }
  assert {
    condition     = aws_subnet.public[0].cidr_block == "10.0.0.0/20" && aws_subnet.private[0].cidr_block == "10.0.128.0/20"
    error_message = "subnet ranges are not carved as documented"
  }
  assert {
    condition     = length(aws_nat_gateway.this) == 1 && length(aws_route.private_nat) == 2
    error_message = "single mode needs one NAT gateway used by every private route table"
  }
  assert {
    condition     = alltrue([for s in aws_subnet.public : s.map_public_ip_on_launch == false])
    error_message = "public subnets must not hand out public IPs automatically"
  }
  assert {
    condition     = aws_flow_log.this.traffic_type == "ALL"
    error_message = "flow logs must record accepted and rejected traffic"
  }
}

run "one_nat_per_az_for_resilience" {
  command = apply

  variables {
    availability_zones = ["eu-west-1a", "eu-west-1b", "eu-west-1c"]
    nat_gateway_mode   = "per_az"
  }

  assert {
    condition     = length(aws_nat_gateway.this) == 3
    error_message = "per_az mode needs one NAT gateway per AZ"
  }
  assert {
    condition = alltrue([
      for i in range(3) : aws_route.private_nat[i].nat_gateway_id == aws_nat_gateway.this[i].id
    ])
    error_message = "each private route table must use the NAT gateway in its own AZ"
  }
}

run "no_nat_means_no_outbound_route" {
  command = apply

  variables {
    nat_gateway_mode = "none"
  }

  assert {
    condition     = length(aws_nat_gateway.this) == 0 && length(aws_route.private_nat) == 0
    error_message = "none mode must not create NAT gateways or default routes"
  }
}

run "rejects_unknown_nat_mode" {
  command = plan

  variables {
    nat_gateway_mode = "two"
  }

  expect_failures = [var.nat_gateway_mode]
}

run "rejects_a_single_az" {
  command = plan

  variables {
    availability_zones = ["eu-west-1a"]
  }

  expect_failures = [var.availability_zones]
}

run "rejects_duplicate_zones" {
  command = plan

  variables {
    availability_zones = ["eu-west-1a", "eu-west-1a"]
  }

  expect_failures = [var.availability_zones]
}
