variable "origins" {
  description = <<EOT
One or more origins for this distribution.

Set `vpc_origin_config` to serve from an ALB, NLB or EC2 instance in a private subnet. With `arn`, the module creates a VPC origin for that resource; its `http_port`, `https_port`, `origin_protocol_policy` and `origin_ssl_protocols` configure the VPC origin itself. With `vpc_origin_id`, an existing VPC origin is used and those settings are ignored (`owner_account_id` applies only to a VPC origin shared from another account). `domain_name` stays the resource's DNS name, as for a custom origin.

The module keys the VPC origins it creates by `origin_id`, so set `origin_id` when `domain_name` is not known until apply. `vpc_origin_id`, when used, must be known at plan time.
EOT
  type = list(object({
    domain_name         = string
    connection_attempts = optional(number)
    connection_timeout  = optional(number)
    custom_headers = optional(list(object({
      name  = string
      value = string
    })))
    # Retained only to detect the removed `custom_header` attribute so it is not
    # silently dropped during type conversion. See the validation block below.
    custom_header = optional(object({
      name  = string
      value = string
    }))
    custom_origin_config = optional(object({
      http_port                = optional(number)
      https_port               = optional(number)
      origin_keepalive_timeout = optional(number)
      origin_protocol_policy   = optional(string)
      origin_read_timeout      = optional(number)
      origin_ssl_protocols     = optional(list(string))
    }))
    origin_path      = optional(string)
    origin_id        = optional(string)
    s3_origin_config = optional(string)
    # Legacy Origin Access Identity path (origin-access-identity/cloudfront/<ID>).
    # When set, used for this S3 origin instead of the module's Origin Access Control.
    origin_access_identity = optional(string)
    origin_shield = optional(object({
      enabled              = optional(bool)
      origin_shield_region = optional(string)
    }))
    vpc_origin_config = optional(object({
      arn                      = optional(string)
      vpc_origin_id            = optional(string)
      owner_account_id         = optional(string)
      name                     = optional(string)
      http_port                = optional(number, 80)
      https_port               = optional(number, 443)
      origin_protocol_policy   = optional(string, "https-only")
      origin_ssl_protocols     = optional(list(string), ["TLSv1.2"])
      origin_keepalive_timeout = optional(number)
      origin_read_timeout      = optional(number)
    }))
  }))

  validation {
    condition     = alltrue([for origin in var.origins : origin.custom_header == null])
    error_message = "The `custom_header` attribute has been removed in favor of `custom_headers` (a list). Please rename `custom_header = { ... }` to `custom_headers = [{ ... }]` in each origin so your headers are not silently dropped."
  }

  validation {
    condition     = alltrue([for origin in var.origins : origin.origin_access_identity == null || origin.s3_origin_config != null])
    error_message = "`origin_access_identity` only applies to S3 origins. Set `s3_origin_config` on every origin that sets `origin_access_identity`."
  }

  validation {
    condition     = alltrue([for origin in var.origins : origin.vpc_origin_config == null || (origin.custom_origin_config == null && origin.s3_origin_config == null)])
    error_message = "An origin with `vpc_origin_config` cannot also set `custom_origin_config` or `s3_origin_config`."
  }

  validation {
    condition     = alltrue([for origin in var.origins : origin.vpc_origin_config == null ? true : (origin.vpc_origin_config.arn == null) != (origin.vpc_origin_config.vpc_origin_id == null)])
    error_message = "`vpc_origin_config` needs exactly one of `arn` (the module creates a VPC origin for that ALB, NLB or EC2 instance) or `vpc_origin_id` (an existing VPC origin)."
  }

  validation {
    condition     = alltrue([for origin in var.origins : origin.vpc_origin_config == null ? true : contains(["http-only", "https-only", "match-viewer"], origin.vpc_origin_config.origin_protocol_policy)])
    error_message = "vpc_origin_config.origin_protocol_policy must be one of [http-only, https-only, match-viewer]."
  }

  validation {
    condition     = alltrue([for origin in var.origins : origin.origin_access_identity == null ? true : can(regex("^origin-access-identity/cloudfront/[A-Z0-9]+$", origin.origin_access_identity))])
    error_message = "`origin_access_identity` must be an OAI path like `origin-access-identity/cloudfront/E2QWRUHEXAMPLE` (the OAI's `cloudfront_access_identity_path`), not a bare ID or IAM ARN."
  }
}
