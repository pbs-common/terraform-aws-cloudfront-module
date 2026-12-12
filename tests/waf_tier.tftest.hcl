# Plan-only tests for the WAF tier classification tag on the distribution. The mocked provider
# means no AWS credentials are needed: run with `terraform test` from the repo root.

mock_provider "aws" {}

variables {
  organization = "example"
  environment  = "dev"
  product      = "tftest-cdn"
  owner        = "plops"
  repo         = "https://github.com/pbs/terraform-aws-cloudfront-module.git"
  create_cname = false
  acm_arn      = "arn:aws:acm:us-east-1:123456789012:certificate/12345678-1234-1234-1234-123456789012"
  aliases      = ["tftest.example.com"]
  origins = [{
    domain_name = "origin.example.com"
    custom_origin_config = {
      http_port                = 80
      https_port               = 443
      origin_keepalive_timeout = 5
      origin_protocol_policy   = "https-only"
      origin_read_timeout      = 30
      origin_ssl_protocols     = ["TLSv1.2"]
    }
  }]
}

run "default_tier_is_protected" {
  command = plan
  assert {
    condition     = aws_cloudfront_distribution.cdn.tags["pbs:waf-tier"] == "protected"
    error_message = "The distribution must carry pbs:waf-tier = protected by default."
  }
}

run "read_only_is_accepted" {
  command = plan
  variables {
    waf_tier = "read-only"
  }
  assert {
    condition     = aws_cloudfront_distribution.cdn.tags["pbs:waf-tier"] == "read-only"
    error_message = "The distribution must carry the waf_tier it was given."
  }
}

run "other_values_are_refused" {
  command = plan
  variables {
    waf_tier = "unprotected"
  }
  expect_failures = [var.waf_tier]
}

run "caller_tags_cannot_override_the_tier" {
  command = plan
  variables {
    waf_tier = "read-only"
    tags     = { "pbs:waf-tier" = "bogus" }
  }
  assert {
    condition     = aws_cloudfront_distribution.cdn.tags["pbs:waf-tier"] == "read-only"
    error_message = "Caller tags must not override pbs:waf-tier."
  }
}
