variable "name" {
  description = "(optional) name of the distribution. Used as the default for DNS creation when configured"
  default     = null
  type        = string
}

variable "enabled" {
  description = "(optional) enable cloudfront"
  default     = true
  type        = bool
}

variable "is_ipv6_enabled" {
  description = "(optional) enable ipv6"
  default     = true
  type        = bool
}

variable "default_root_object" {
  description = "(optional) default root object to be served from cdn. e.g. index.hml"
  default     = null
  type        = string
}

variable "cloudfront_default_certificate" {
  description = "(optional) use cloudfront default ssl certificate"
  default     = false
  type        = bool
}

variable "minimum_protocol_version" {
  description = "(optional) tls minimum protocol version"
  default     = "TLSv1.2_2021"
  type        = string
}

variable "ssl_support_method" {
  description = "(optional) ssl support method (one of vip or sni-only)"
  default     = "sni-only"
  type        = string
}

variable "default_behavior_allowed_methods" {
  description = "(optional) default behavior allowed methods"
  default     = ["GET", "HEAD"]
  type        = list(string)
}

variable "default_behavior_cached_methods" {
  description = "(optional) default behavior cached methods"
  default     = ["GET", "HEAD"]
  type        = list(string)
}

variable "default_origin_id" {
  description = "(optional) default origin origin id"
  default     = null
  type        = string
}

variable "default_behavior_lambda_function_associations" {
  description = "(optional) default behavior lambda function associations"
  default     = []
  type = list(object({
    event_type   = string
    lambda_arn   = string
    include_body = optional(bool, false)
  }))
}

variable "default_behavior_function_associations" {
  description = "(optional) default behavior function associations"
  default     = []
  type = list(object({
    event_type   = string
    function_arn = string
  }))
}

variable "viewer_protocol_policy" {
  description = "(optional) viewer protocol policy"
  default     = "redirect-to-https"
  type        = string
}

variable "compress" {
  description = "(optional) gzip compress response"
  default     = true
  type        = bool
}

variable "price_class" {
  description = "(optional) price class for the distribution"
  default     = "PriceClass_100"
  type        = string
}

variable "restriction_type" {
  description = "(optional) type of restriction for CDN"
  default     = "none"
  type        = string
}

variable "restriction_locations" {
  description = "(optional) locations to use in access restriction (whitelist or blacklist based on restriction_type)"
  default     = []
  type        = list(string)
}

variable "aliases" {
  description = "(optional) CNAME(s) that are allowed to be used for this cdn. Default is `product`.`primary_hosted_zone`. e.g. [service.example.com] --> [service.example.com]"
  default     = null
  type        = list(string)
}

variable "cnames" {
  description = "(optional) CNAME(s) that are going to be created for this cdn in the primary_hosted_zone. This can be set to [] to avoid creating a CNAME for the app. This can be useful for CDNs. Default is `product`. e.g. [service] --> [example.example.com]"
  default     = null
  type        = list(string)
}

variable "create_cname" {
  description = "(optional) create CNAME(s) that point to CloudFront distribution"
  default     = true
  type        = bool
}

variable "comment" {
  description = "(optional) comment for the CDN"
  default     = null
  type        = string
}

variable "acm_arn" {
  description = "(optional) ARN for the ACM cert used for the CloudFront distribution"
  default     = null
  type        = string
}

variable "custom_error_response" {
  description = "(optional) set of one or more custom error response elements"
  default     = []
  type        = list(any)
}

variable "logging_config" {
  description = "(optional) logging configuration that controls how logs are written to your distribution (maximum one)"
  default     = []
  type = list(object({
    logging_bucket  = string
    logging_prefix  = optional(string)
    logging_cookies = optional(bool, false)
  }))
}

variable "ordered_cache_behavior" {
  description = "(optional) an ordered list of cache behaviors resource for this distribution"
  default     = []
  type = list(object({
    path_pattern     = string
    target_origin_id = string

    cache_policy_id            = optional(string)
    origin_request_policy_id   = optional(string)
    response_headers_policy_id = optional(string)

    forwarded_values = optional(object({
      query_string            = bool
      query_string_cache_keys = optional(list(string))
      headers                 = optional(list(string))
      cookies = object({
        forward           = string
        whitelisted_names = optional(list(string))
      })
    }))

    allowed_methods           = optional(list(string), ["GET", "HEAD"])
    cached_methods            = optional(list(string), ["GET", "HEAD"])
    compress                  = optional(bool, true)
    field_level_encryption_id = optional(string)
    viewer_protocol_policy    = optional(string, "redirect-to-https")
    smooth_streaming          = optional(bool)
    trusted_key_groups        = optional(list(string))
    trusted_signers           = optional(list(string))

    min_ttl     = optional(number)
    default_ttl = optional(number)
    max_ttl     = optional(number)

    lambda_function_associations = optional(list(object({
      event_type   = optional(string, "viewer-request")
      lambda_arn   = string
      include_body = optional(bool, false)
    })))
    function_associations = optional(list(object({
      event_type   = optional(string, "viewer-request")
      function_arn = string
    })))
  }))
}

variable "web_acl_id" {
  description = "(optional) unique identifier that specifies the AWS WAF web ACL"
  default     = null
  type        = string
}

variable "dns_evaluate_target_health" {
  description = "(optional) evaluate health of endpoints by querying DNS records. Only applies when `dns_record_type` is `A`"
  default     = false
  type        = bool
}

variable "dns_record_type" {
  description = "(optional) type of the DNS record(s) created for the cdn. `A` creates alias records to the distribution, `CNAME` creates standard CNAME records pointing at the distribution's domain name"
  default     = "A"
  type        = string
  validation {
    condition     = contains(["A", "CNAME"], var.dns_record_type)
    error_message = "The dns_record_type variable must be one of [A, CNAME]."
  }
}

variable "dns_ttl" {
  description = "(optional) TTL in seconds of the DNS record(s). Only applies when `dns_record_type` is `CNAME`"
  default     = 300
  type        = number
  validation {
    condition     = var.dns_ttl >= 0
    error_message = "The dns_ttl variable must be a non-negative number."
  }
}

variable "default_forwarded_values" {
  description = "(optional) forwarded values for the default cache behavior. Use this for legacy configurations that cannot use cache policies. Mutually exclusive with default_cache_policy_id/default_cache_policy_name."
  default     = null
  type = object({
    query_string            = bool
    query_string_cache_keys = optional(list(string))
    headers                 = optional(list(string))
    cookies = object({
      forward           = string
      whitelisted_names = optional(list(string))
    })
  })
}
variable "default_min_ttl" {
  description = "(optional) minimum TTL for the default cache behavior. Only used with default_forwarded_values."
  default     = 0
  type        = number
}

variable "default_default_ttl" {
  description = "(optional) default TTL for the default cache behavior. Only used with default_forwarded_values."
  default     = 86400
  type        = number
}

variable "default_max_ttl" {
  description = "(optional) maximum TTL for the default cache behavior. Only used with default_forwarded_values."
  default     = 31536000
  type        = number
}
variable "default_cache_policy_id" {
  description = "(optional) policy id for the cache policy of the default cache behavior. If null, a lookup on default_cache_policy_name will be attempted. Ignored when default_forwarded_values is set."
  default     = null
  type        = string
}

variable "default_cache_policy_name" {
  description = "(optional) policy name for the cache policy of the default cache behavior"
  default     = "Managed-CachingDisabled"
  type        = string
}

variable "default_origin_request_policy_id" {
  description = "(optional) policy id for the origin request policy of the default cache behavior. If null, a lookup on default_origin_request_policy_name will be attempted."
  default     = null
  type        = string
}

variable "default_origin_request_policy_name" {
  description = "(optional) policy name for the origin request policy of the default cache behavior"
  default     = null
  type        = string
}

variable "default_response_headers_policy_id" {
  description = "(optional) policy id for the response headers policy of the default cache behavior. If null, a lookup on default_response_headers_policy_name will be attempted."
  default     = null
  type        = string
}

variable "default_response_headers_policy_name" {
  description = "(optional) policy name for the response headers policy of the default cache behavior"
  default     = null
  type        = string
}

variable "http_version" {
  description = "(optional) The maximum HTTP version to support on the distribution. Allowed values are http1.1, http2, http2and3 and http3."
  default     = "http2and3"
  type        = string
}

variable "v2_logging" {
  description = "(optional) enable v2 logging for the distribution"
  default     = null
  type = object({
    s3_bucket_arn               = string
    s3_prefix                   = optional(string, "cloudfront_access_logs")
    suffix_path                 = optional(string, "/{accountid}/{distributionid}/{yyyy}/{MM}/{dd}/{HH}/")
    output_format               = optional(string, "parquet")
    enable_hive_compatible_path = optional(bool, true)
    field_delimiter             = optional(string)
    record_fields               = optional(list(string))
  })
}

variable "origin_groups" {
  description = <<EOT
(optional) Origin groups for failover between two origins.

Each group gives CloudFront a primary and a secondary origin: a request that gets one of
`failover_status_codes` from the first member is retried against the second. Point a behavior at
the group by using the group's `origin_id` as `default_origin_id` or as a behavior's
`target_origin_id`.

Both `members` must be `origin_id`s of origins declared in `origins`, in priority order, and a
group takes exactly two.

```hcl
origin_groups = [
  {
    origin_id             = "failover-group"
    failover_status_codes = [403, 404]
    members               = ["own-bucket", "fallback-bucket"]
  }
]
```
EOT
  default     = []
  type = list(object({
    origin_id             = string
    failover_status_codes = list(number)
    members               = list(string)
  }))

  validation {
    condition     = alltrue([for g in var.origin_groups : length(g.members) == 2])
    error_message = "Each origin group must have exactly two members: the primary origin followed by the failover origin."
  }

  validation {
    condition     = alltrue([for g in var.origin_groups : length(distinct(g.members)) == 2])
    error_message = "An origin group's two members must be different origins."
  }

  validation {
    condition     = alltrue([for g in var.origin_groups : length(g.failover_status_codes) > 0])
    error_message = "Each origin group must list at least one failover status code."
  }

  validation {
    condition     = alltrue([for g in var.origin_groups : alltrue([for c in g.failover_status_codes : contains([400, 403, 404, 416, 500, 502, 503, 504], c)])])
    error_message = "CloudFront only fails over on status codes 400, 403, 404, 416, 500, 502, 503 and 504."
  }

  validation {
    condition     = length(distinct([for g in var.origin_groups : g.origin_id])) == length(var.origin_groups)
    error_message = "Each origin group's origin_id must be unique."
  }
}

variable "default_behavior_trusted_key_groups" {
  description = "(optional) Key groups whose public keys CloudFront uses to verify the signatures of signed URLs and signed cookies on the default cache behavior. When set, the default behavior serves only signed requests. `ordered_cache_behavior` entries carry their own `trusted_key_groups`."
  default     = null
  type        = list(string)
}

variable "primary_hosted_zone" {
  description = "(optional) Name of the primary hosted zone for DNS. e.g. primary_hosted_zone = example.org --> service.example.org. Required unless DNS is managed elsewhere: set it to null only when `create_cname` is false, `aliases` are given explicitly, and `acm_arn` is supplied, since each of those otherwise derives from the zone name."
  default     = null
  type        = string

  validation {
    condition     = var.primary_hosted_zone != null || !var.create_cname
    error_message = "A primary_hosted_zone is required to create CNAME records. Set create_cname = false if DNS is managed elsewhere."
  }

  validation {
    condition     = var.primary_hosted_zone != null || var.aliases != null
    error_message = "A primary_hosted_zone is required to derive the distribution's aliases. Pass aliases explicitly if DNS is managed elsewhere."
  }

  validation {
    condition     = var.primary_hosted_zone != null || var.acm_arn != null
    error_message = "A primary_hosted_zone is required to look up the wildcard ACM certificate. Pass acm_arn explicitly if DNS is managed elsewhere."
  }
}

variable "waf_tier" {
  description = "WAF tier classification tag value, written to the pbs:waf-tier tag. One of protected or read-only. Applied after var.tags, so it cannot be overridden through them."
  default     = "protected"
  type        = string
  validation {
    condition     = contains(["protected", "read-only"], var.waf_tier)
    error_message = "The waf_tier variable must be one of [protected, read-only]."
  }
}
