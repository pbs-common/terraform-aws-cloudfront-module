# VPC origin tests. The mocked provider means no AWS credentials are needed and nothing is created.

mock_provider "aws" {
  mock_data "aws_default_tags" {
    defaults = {
      tags = {}
    }
  }

  mock_data "aws_acm_certificate" {
    defaults = {
      arn = "arn:aws:acm:us-east-1:123456789012:certificate/wildcard"
    }
  }

  mock_data "aws_route53_zone" {
    defaults = {
      zone_id = "Z123EXAMPLE"
    }
  }

  mock_resource "aws_cloudfront_vpc_origin" {
    defaults = {
      id = "vo_EXAMPLE"
    }
  }
}

variables {
  organization        = "example"
  environment         = "dev"
  product             = "tftest-cf"
  owner               = "plops"
  repo                = "https://github.com/pbs-common/terraform-aws-cloudfront-module.git"
  primary_hosted_zone = "example.org"
  create_cname        = false
  # The cache policy data source's id is not computed in the schema, so mocks cannot fill it.
  default_cache_policy_id = "my-policy"
}

run "vpc_origin_created_from_arn" {
  command = apply

  variables {
    origins = [{
      domain_name = "internal-app-123.us-east-1.elb.amazonaws.com"
      origin_id   = "app"
      vpc_origin_config = {
        arn                 = "arn:aws:elasticloadbalancing:us-east-1:123456789012:loadbalancer/app/app/abc123"
        origin_read_timeout = 60
      }
    }]
  }

  assert {
    condition     = aws_cloudfront_vpc_origin.vpc_origin["app"].vpc_origin_endpoint_config[0].name == "tftest-cf-app"
    error_message = "The VPC origin name defaults from the module name and origin_id."
  }

  assert {
    condition     = aws_cloudfront_vpc_origin.vpc_origin["app"].vpc_origin_endpoint_config[0].https_port == 443 && aws_cloudfront_vpc_origin.vpc_origin["app"].vpc_origin_endpoint_config[0].origin_protocol_policy == "https-only"
    error_message = "VPC origin endpoint settings default like a custom origin's."
  }

  assert {
    condition     = one(one(aws_cloudfront_distribution.cdn.origin).vpc_origin_config).vpc_origin_id == "vo_EXAMPLE"
    error_message = "The distribution origin must use the VPC origin the module created."
  }

  assert {
    condition     = one(one(aws_cloudfront_distribution.cdn.origin).vpc_origin_config).origin_read_timeout == 60
    error_message = "Timeouts are set on the distribution's origin."
  }

  assert {
    condition     = length(one(aws_cloudfront_distribution.cdn.origin).custom_origin_config) == 0 && one(aws_cloudfront_distribution.cdn.origin).origin_access_control_id == null
    error_message = "A VPC origin gets no custom origin config or origin access control."
  }

  assert {
    condition     = output.vpc_origins["app"].id == "vo_EXAMPLE"
    error_message = "Created VPC origins are output by origin_id."
  }
}

run "vpc_origin_name_from_domain" {
  command = plan

  variables {
    origins = [{
      domain_name = "app.example.org"
      vpc_origin_config = {
        arn = "arn:aws:ec2:us-east-1:123456789012:instance/i-0123456789abcdef0"
      }
    }]
  }

  assert {
    condition     = aws_cloudfront_vpc_origin.vpc_origin["app.example.org"].vpc_origin_endpoint_config[0].name == "tftest-cf-app-example-org"
    error_message = "Punctuation in the origin_id is replaced in the default VPC origin name."
  }
}

run "existing_vpc_origin_id" {
  command = plan

  variables {
    origins = [{
      domain_name = "internal-app-123.us-east-1.elb.amazonaws.com"
      vpc_origin_config = {
        vpc_origin_id    = "vo_SHARED"
        owner_account_id = "210987654321"
      }
    }]
  }

  assert {
    condition     = length(aws_cloudfront_vpc_origin.vpc_origin) == 0
    error_message = "No VPC origin is created when vpc_origin_id is given."
  }

  assert {
    condition     = one(one(aws_cloudfront_distribution.cdn.origin).vpc_origin_config).vpc_origin_id == "vo_SHARED" && one(one(aws_cloudfront_distribution.cdn.origin).vpc_origin_config).owner_account_id == "210987654321"
    error_message = "The given VPC origin is used as is."
  }
}

run "vpc_origin_alongside_other_origins" {
  command = plan

  variables {
    origins = [
      {
        domain_name      = "bucket.s3.us-east-1.amazonaws.com"
        s3_origin_config = "s3"
      },
      {
        domain_name = "internal-app-123.us-east-1.elb.amazonaws.com"
        origin_id   = "app"
        vpc_origin_config = {
          arn = "arn:aws:elasticloadbalancing:us-east-1:123456789012:loadbalancer/app/app/abc123"
        }
      },
    ]
  }

  assert {
    condition     = keys(aws_cloudfront_vpc_origin.vpc_origin) == ["app"]
    error_message = "Only origins with vpc_origin_config get a VPC origin."
  }

  assert {
    condition     = aws_cloudfront_distribution.cdn.default_cache_behavior[0].target_origin_id == "bucket.s3.us-east-1.amazonaws.com"
    error_message = "The default behavior still targets the first origin."
  }
}

run "vpc_origin_needs_arn_or_id" {
  command = plan

  variables {
    origins = [{
      domain_name       = "internal-app-123.us-east-1.elb.amazonaws.com"
      vpc_origin_config = {}
    }]
  }

  expect_failures = [var.origins]
}

run "vpc_origin_not_both_arn_and_id" {
  command = plan

  variables {
    origins = [{
      domain_name = "internal-app-123.us-east-1.elb.amazonaws.com"
      vpc_origin_config = {
        arn           = "arn:aws:elasticloadbalancing:us-east-1:123456789012:loadbalancer/app/app/abc123"
        vpc_origin_id = "vo_SHARED"
      }
    }]
  }

  expect_failures = [var.origins]
}

run "vpc_origin_cannot_be_custom" {
  command = plan

  variables {
    origins = [{
      domain_name          = "internal-app-123.us-east-1.elb.amazonaws.com"
      custom_origin_config = { origin_protocol_policy = "https-only" }
      vpc_origin_config = {
        arn = "arn:aws:elasticloadbalancing:us-east-1:123456789012:loadbalancer/app/app/abc123"
      }
    }]
  }

  expect_failures = [var.origins]
}

run "vpc_origin_protocol_policy" {
  command = plan

  variables {
    origins = [{
      domain_name = "internal-app-123.us-east-1.elb.amazonaws.com"
      vpc_origin_config = {
        arn                    = "arn:aws:elasticloadbalancing:us-east-1:123456789012:loadbalancer/app/app/abc123"
        origin_protocol_policy = "https"
      }
    }]
  }

  expect_failures = [var.origins]
}
