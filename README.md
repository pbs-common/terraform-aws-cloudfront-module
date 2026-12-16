# PBS TF CloudFront module

## Installation

### Using the Repo Source

Use this URL for the source of the module. See the usage examples below for more details.

```hcl
github.com/pbs/terraform-aws-cloudfront-module?ref=6.1.0
```

### Alternative Installation Methods

More information can be found on these install methods and more in [the documentation here](./docs/general/install).

## Usage

This module creates a CloudFront distribution.

If configured to integrate with an S3 bucket (`s3_origin_config` set on an origin), the module's origin access control will be attached to that origin. Origins with `vpc_origin_config` are served from a private ALB, NLB or EC2 instance through a VPC origin the module creates (see [VPC origins](#vpc-origins)).

Integrate this module like so:

```hcl
module "cloudfront" {
  source = "github.com/pbs/terraform-aws-cloudfront-module?ref=6.1.0"

  # Required Parameters
  primary_hosted_zone = "example.com"
  origins = [{
    domain_name = module.service.domain_name
    custom_origin_config = {
      http_port                = 80
      https_port               = 443
      origin_keepalive_timeout = 5
      origin_protocol_policy   = "https-only"
      origin_read_timeout      = 30
      origin_ssl_protocols = [
        "TLSv1.2",
      ]
    }
  }]

  # Tagging Parameters
  organization = var.organization
  environment  = var.environment
  product      = var.product
  repo         = var.repo

  # Optional Parameters
}
```

### Origin groups

`origin_groups` gives CloudFront a primary and a failover origin: a request answered by the first member with one of `failover_status_codes` is retried against the second. Point a behavior at the group by using the group's `origin_id` as `default_origin_id`, or as a behavior's `target_origin_id`.

```hcl
origin_groups = [
  {
    origin_id             = "failover-group"
    failover_status_codes = [403, 404]
    members               = ["own-bucket", "fallback-bucket"]
  }
]

default_origin_id = "failover-group"
```

Both members must be `origin_id`s of origins declared in `origins`, in priority order, and a group takes exactly two. See [the origin-group example](/examples/origin-group).

### VPC origins

A VPC origin lets CloudFront reach an ALB, NLB or EC2 instance in a private subnet, with no public endpoint. Set `vpc_origin_config` on an origin in place of `custom_origin_config`. It takes the same port, protocol and timeout settings, plus the `arn` of the resource. The module creates the VPC origin and points the distribution's origin at it. `domain_name` stays the resource's DNS name, as for a custom origin.

```hcl
origins = [{
  domain_name = module.service.domain_name
  origin_id   = "service"
  vpc_origin_config = {
    arn                    = module.service.lb_arn
    origin_protocol_policy = "https-only"
    origin_read_timeout    = 30
  }
}]
```

The module keys the VPC origins it creates by `origin_id`. Set `origin_id` to a fixed string whenever `domain_name` comes from a resource created in the same apply. The VPC origin's name defaults to `<name>-<origin_id>` with punctuation replaced by dashes, and `vpc_origin_config.name` overrides it. Created VPC origins are returned in the `vpc_origins` output.

To use a VPC origin that already exists, pass its `vpc_origin_id` instead of `arn`. The port, protocol and SSL settings then belong to that VPC origin and are ignored here. `vpc_origin_id` must be known at plan time.

Things the module does not handle for you:

- The VPC needs an internet gateway, even though CloudFront traffic doesn't route through it.
- The resource's security group must allow inbound traffic from CloudFront, either through the `com.amazonaws.global.cloudfront.origin-facing` managed prefix list or through the `CloudFront-VPCOrigins-Service-SG` security group that CloudFront creates in the VPC with the first VPC origin.
- An NLB must have a security group attached. Gateway Load Balancers are not supported.
- Lambda@Edge origin request and origin response triggers do not run for VPC origins.
- CloudFront will not update a VPC origin while a distribution uses it. Changing the endpoint settings of a VPC origin the module created may fail until the origin is removed from the distribution. Creating or updating a VPC origin can take up to 15 minutes.

See [the VPC origin example](/examples/vpc).

### Legacy origin access identity

S3 origins use the module's origin access control (OAC) by default. To keep an existing origin access identity (OAI) instead — for example on a distribution being imported whose bucket policy still trusts an OAI — set `origin_access_identity` on that origin to the OAI's path. The OAC is then not attached to that origin.

```hcl
origins = [{
  domain_name            = module.s3.regional_domain_name
  s3_origin_config       = module.s3.name
  origin_access_identity = aws_cloudfront_origin_access_identity.oai.cloudfront_access_identity_path
}]
```

The bucket policy must grant the OAI's `iam_arn` access to the objects. See [the S3 OAI example](/examples/s3-oai).

### Signed URLs

`default_behavior_trusted_key_groups` sets the key groups whose public keys CloudFront uses to verify signed URLs and signed cookies on the default behavior, so that behavior serves only signed requests. `ordered_cache_behavior` entries carry their own `trusted_key_groups`.

### DNS

By default this module creates the distribution's CNAME records and derives both the aliases and the wildcard ACM certificate from `primary_hosted_zone`.

The records are alias `A` records by default. Set `dns_record_type = "CNAME"` to create standard CNAME records pointing at the distribution's domain name instead, with a TTL of `dns_ttl` (default `300`). `dns_evaluate_target_health` only applies to `A` records. Note that switching the type of an existing deployment replaces the records, and a CNAME cannot be created at the zone apex.

`primary_hosted_zone` is optional, for the case where DNS is managed outside this module — but leaving it null means supplying everything that otherwise comes from it: `create_cname = false`, explicit `aliases`, and an explicit `acm_arn`. Variable validation will tell you which of the three is missing. The hosted zone itself is only read when the module creates records, so no zone of that name needs to exist in the account otherwise.

## Adding This Version of the Module

If this repo is added as a subtree, then the version of the module should be close to the version shown here:

`6.1.0`

Note, however that subtrees can be altered as desired within repositories.

Further documentation on usage can be found [here](./docs).

Below is automatically generated documentation on this Terraform module using [terraform-docs][terraform-docs]

---

[terraform-docs]: https://github.com/terraform-docs/terraform-docs

## Requirements

| Name | Version |
|------|---------|
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.13.0 |
| <a name="requirement_aws"></a> [aws](#requirement\_aws) | >= 6.0.0 |

## Providers

| Name | Version |
|------|---------|
| <a name="provider_aws"></a> [aws](#provider\_aws) | 6.74.0 |

## Modules

No modules.

## Resources

| Name | Type |
|------|------|
| [aws_cloudfront_distribution.cdn](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudfront_distribution) | resource |
| [aws_cloudfront_origin_access_control.oac](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudfront_origin_access_control) | resource |
| [aws_cloudfront_vpc_origin.vpc_origin](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudfront_vpc_origin) | resource |
| [aws_cloudwatch_log_delivery.log_delivery](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudwatch_log_delivery) | resource |
| [aws_cloudwatch_log_delivery_destination.delivery_destination](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudwatch_log_delivery_destination) | resource |
| [aws_cloudwatch_log_delivery_source.delivery_source](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudwatch_log_delivery_source) | resource |
| [aws_route53_record.dns](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/route53_record) | resource |
| [aws_acm_certificate.primary_acm_wildcard_cert](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/acm_certificate) | data source |
| [aws_cloudfront_cache_policy.cache_policy](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/cloudfront_cache_policy) | data source |
| [aws_cloudfront_origin_request_policy.origin_request_policy](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/cloudfront_origin_request_policy) | data source |
| [aws_cloudfront_response_headers_policy.response_headers_policy](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/cloudfront_response_headers_policy) | data source |
| [aws_default_tags.common_tags](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/default_tags) | data source |
| [aws_route53_zone.primary_hosted_zone](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/route53_zone) | data source |

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| <a name="input_environment"></a> [environment](#input\_environment) | Environment (sharedtools, dev, staging, qa, prod) | `string` | n/a | yes |
| <a name="input_organization"></a> [organization](#input\_organization) | Organization using this module. Used to prefix tags so that they are easily identified as being from your organization | `string` | n/a | yes |
| <a name="input_origins"></a> [origins](#input\_origins) | One or more origins for this distribution.<br/><br/>Set `vpc_origin_config` to serve from an ALB, NLB or EC2 instance in a private subnet. With `arn`, the module creates a VPC origin for that resource; its `http_port`, `https_port`, `origin_protocol_policy` and `origin_ssl_protocols` configure the VPC origin itself. With `vpc_origin_id`, an existing VPC origin is used and those settings are ignored (`owner_account_id` applies only to a VPC origin shared from another account). `domain_name` stays the resource's DNS name, as for a custom origin.<br/><br/>The module keys the VPC origins it creates by `origin_id`, so set `origin_id` when `domain_name` is not known until apply. `vpc_origin_id`, when used, must be known at plan time. | <pre>list(object({<br/>    domain_name         = string<br/>    connection_attempts = optional(number)<br/>    connection_timeout  = optional(number)<br/>    custom_headers = optional(list(object({<br/>      name  = string<br/>      value = string<br/>    })))<br/>    # Retained only to detect the removed `custom_header` attribute so it is not<br/>    # silently dropped during type conversion. See the validation block below.<br/>    custom_header = optional(object({<br/>      name  = string<br/>      value = string<br/>    }))<br/>    custom_origin_config = optional(object({<br/>      http_port                = optional(number)<br/>      https_port               = optional(number)<br/>      origin_keepalive_timeout = optional(number)<br/>      origin_protocol_policy   = optional(string)<br/>      origin_read_timeout      = optional(number)<br/>      origin_ssl_protocols     = optional(list(string))<br/>    }))<br/>    origin_path      = optional(string)<br/>    origin_id        = optional(string)<br/>    s3_origin_config = optional(string)<br/>    # Legacy Origin Access Identity path (origin-access-identity/cloudfront/<ID>).<br/>    # When set, used for this S3 origin instead of the module's Origin Access Control.<br/>    origin_access_identity = optional(string)<br/>    origin_shield = optional(object({<br/>      enabled              = optional(bool)<br/>      origin_shield_region = optional(string)<br/>    }))<br/>    vpc_origin_config = optional(object({<br/>      arn                      = optional(string)<br/>      vpc_origin_id            = optional(string)<br/>      owner_account_id         = optional(string)<br/>      name                     = optional(string)<br/>      http_port                = optional(number, 80)<br/>      https_port               = optional(number, 443)<br/>      origin_protocol_policy   = optional(string, "https-only")<br/>      origin_ssl_protocols     = optional(list(string), ["TLSv1.2"])<br/>      origin_keepalive_timeout = optional(number)<br/>      origin_read_timeout      = optional(number)<br/>    }))<br/>  }))</pre> | n/a | yes |
| <a name="input_owner"></a> [owner](#input\_owner) | Tag used to group resources according to product | `string` | n/a | yes |
| <a name="input_product"></a> [product](#input\_product) | Tag used to group resources according to product | `string` | n/a | yes |
| <a name="input_repo"></a> [repo](#input\_repo) | Tag used to point to the repo using this module | `string` | n/a | yes |
| <a name="input_acm_arn"></a> [acm\_arn](#input\_acm\_arn) | (optional) ARN for the ACM cert used for the CloudFront distribution | `string` | `null` | no |
| <a name="input_aliases"></a> [aliases](#input\_aliases) | (optional) CNAME(s) that are allowed to be used for this cdn. Default is `product`.`primary_hosted_zone`. e.g. [service.example.com] --> [service.example.com] | `list(string)` | `null` | no |
| <a name="input_cloudfront_default_certificate"></a> [cloudfront\_default\_certificate](#input\_cloudfront\_default\_certificate) | (optional) use cloudfront default ssl certificate | `bool` | `false` | no |
| <a name="input_cnames"></a> [cnames](#input\_cnames) | (optional) CNAME(s) that are going to be created for this cdn in the primary\_hosted\_zone. This can be set to [] to avoid creating a CNAME for the app. This can be useful for CDNs. Default is `product`. e.g. [service] --> [example.example.com] | `list(string)` | `null` | no |
| <a name="input_comment"></a> [comment](#input\_comment) | (optional) comment for the CDN | `string` | `null` | no |
| <a name="input_compress"></a> [compress](#input\_compress) | (optional) gzip compress response | `bool` | `true` | no |
| <a name="input_create_cname"></a> [create\_cname](#input\_create\_cname) | (optional) create CNAME(s) that point to CloudFront distribution | `bool` | `true` | no |
| <a name="input_custom_error_response"></a> [custom\_error\_response](#input\_custom\_error\_response) | (optional) set of one or more custom error response elements | `list(any)` | `[]` | no |
| <a name="input_default_behavior_allowed_methods"></a> [default\_behavior\_allowed\_methods](#input\_default\_behavior\_allowed\_methods) | (optional) default behavior allowed methods | `list(string)` | <pre>[<br/>  "GET",<br/>  "HEAD"<br/>]</pre> | no |
| <a name="input_default_behavior_cached_methods"></a> [default\_behavior\_cached\_methods](#input\_default\_behavior\_cached\_methods) | (optional) default behavior cached methods | `list(string)` | <pre>[<br/>  "GET",<br/>  "HEAD"<br/>]</pre> | no |
| <a name="input_default_behavior_function_associations"></a> [default\_behavior\_function\_associations](#input\_default\_behavior\_function\_associations) | (optional) default behavior function associations | <pre>list(object({<br/>    event_type   = string<br/>    function_arn = string<br/>  }))</pre> | `[]` | no |
| <a name="input_default_behavior_lambda_function_associations"></a> [default\_behavior\_lambda\_function\_associations](#input\_default\_behavior\_lambda\_function\_associations) | (optional) default behavior lambda function associations | <pre>list(object({<br/>    event_type   = string<br/>    lambda_arn   = string<br/>    include_body = optional(bool, false)<br/>  }))</pre> | `[]` | no |
| <a name="input_default_behavior_trusted_key_groups"></a> [default\_behavior\_trusted\_key\_groups](#input\_default\_behavior\_trusted\_key\_groups) | (optional) Key groups whose public keys CloudFront uses to verify the signatures of signed URLs and signed cookies on the default cache behavior. When set, the default behavior serves only signed requests. `ordered_cache_behavior` entries carry their own `trusted_key_groups`. | `list(string)` | `null` | no |
| <a name="input_default_cache_policy_id"></a> [default\_cache\_policy\_id](#input\_default\_cache\_policy\_id) | (optional) policy id for the cache policy of the default cache behavior. If null, a lookup on default\_cache\_policy\_name will be attempted. Ignored when default\_forwarded\_values is set. | `string` | `null` | no |
| <a name="input_default_cache_policy_name"></a> [default\_cache\_policy\_name](#input\_default\_cache\_policy\_name) | (optional) policy name for the cache policy of the default cache behavior | `string` | `"Managed-CachingDisabled"` | no |
| <a name="input_default_default_ttl"></a> [default\_default\_ttl](#input\_default\_default\_ttl) | (optional) default TTL for the default cache behavior. Only used with default\_forwarded\_values. | `number` | `86400` | no |
| <a name="input_default_forwarded_values"></a> [default\_forwarded\_values](#input\_default\_forwarded\_values) | (optional) forwarded values for the default cache behavior. Use this for legacy configurations that cannot use cache policies. Mutually exclusive with default\_cache\_policy\_id/default\_cache\_policy\_name. | <pre>object({<br/>    query_string            = bool<br/>    query_string_cache_keys = optional(list(string))<br/>    headers                 = optional(list(string))<br/>    cookies = object({<br/>      forward           = string<br/>      whitelisted_names = optional(list(string))<br/>    })<br/>  })</pre> | `null` | no |
| <a name="input_default_max_ttl"></a> [default\_max\_ttl](#input\_default\_max\_ttl) | (optional) maximum TTL for the default cache behavior. Only used with default\_forwarded\_values. | `number` | `31536000` | no |
| <a name="input_default_min_ttl"></a> [default\_min\_ttl](#input\_default\_min\_ttl) | (optional) minimum TTL for the default cache behavior. Only used with default\_forwarded\_values. | `number` | `0` | no |
| <a name="input_default_origin_id"></a> [default\_origin\_id](#input\_default\_origin\_id) | (optional) default origin origin id | `string` | `null` | no |
| <a name="input_default_origin_request_policy_id"></a> [default\_origin\_request\_policy\_id](#input\_default\_origin\_request\_policy\_id) | (optional) policy id for the origin request policy of the default cache behavior. If null, a lookup on default\_origin\_request\_policy\_name will be attempted. | `string` | `null` | no |
| <a name="input_default_origin_request_policy_name"></a> [default\_origin\_request\_policy\_name](#input\_default\_origin\_request\_policy\_name) | (optional) policy name for the origin request policy of the default cache behavior | `string` | `null` | no |
| <a name="input_default_response_headers_policy_id"></a> [default\_response\_headers\_policy\_id](#input\_default\_response\_headers\_policy\_id) | (optional) policy id for the response headers policy of the default cache behavior. If null, a lookup on default\_response\_headers\_policy\_name will be attempted. | `string` | `null` | no |
| <a name="input_default_response_headers_policy_name"></a> [default\_response\_headers\_policy\_name](#input\_default\_response\_headers\_policy\_name) | (optional) policy name for the response headers policy of the default cache behavior | `string` | `null` | no |
| <a name="input_default_root_object"></a> [default\_root\_object](#input\_default\_root\_object) | (optional) default root object to be served from cdn. e.g. index.hml | `string` | `null` | no |
| <a name="input_dns_evaluate_target_health"></a> [dns\_evaluate\_target\_health](#input\_dns\_evaluate\_target\_health) | (optional) evaluate health of endpoints by querying DNS records. Only applies when `dns_record_type` is `A` | `bool` | `false` | no |
| <a name="input_dns_record_type"></a> [dns\_record\_type](#input\_dns\_record\_type) | (optional) type of the DNS record(s) created for the cdn. `A` creates alias records to the distribution, `CNAME` creates standard CNAME records pointing at the distribution's domain name | `string` | `"A"` | no |
| <a name="input_dns_ttl"></a> [dns\_ttl](#input\_dns\_ttl) | (optional) TTL in seconds of the DNS record(s). Only applies when `dns_record_type` is `CNAME` | `number` | `300` | no |
| <a name="input_enabled"></a> [enabled](#input\_enabled) | (optional) enable cloudfront | `bool` | `true` | no |
| <a name="input_http_version"></a> [http\_version](#input\_http\_version) | (optional) The maximum HTTP version to support on the distribution. Allowed values are http1.1, http2, http2and3 and http3. | `string` | `"http2and3"` | no |
| <a name="input_is_ipv6_enabled"></a> [is\_ipv6\_enabled](#input\_is\_ipv6\_enabled) | (optional) enable ipv6 | `bool` | `true` | no |
| <a name="input_logging_config"></a> [logging\_config](#input\_logging\_config) | (optional) logging configuration that controls how logs are written to your distribution (maximum one) | <pre>list(object({<br/>    logging_bucket  = string<br/>    logging_prefix  = optional(string)<br/>    logging_cookies = optional(bool, false)<br/>  }))</pre> | `[]` | no |
| <a name="input_minimum_protocol_version"></a> [minimum\_protocol\_version](#input\_minimum\_protocol\_version) | (optional) tls minimum protocol version | `string` | `"TLSv1.2_2021"` | no |
| <a name="input_name"></a> [name](#input\_name) | (optional) name of the distribution. Used as the default for DNS creation when configured | `string` | `null` | no |
| <a name="input_ordered_cache_behavior"></a> [ordered\_cache\_behavior](#input\_ordered\_cache\_behavior) | (optional) an ordered list of cache behaviors resource for this distribution | <pre>list(object({<br/>    path_pattern     = string<br/>    target_origin_id = string<br/><br/>    cache_policy_id            = optional(string)<br/>    origin_request_policy_id   = optional(string)<br/>    response_headers_policy_id = optional(string)<br/><br/>    forwarded_values = optional(object({<br/>      query_string            = bool<br/>      query_string_cache_keys = optional(list(string))<br/>      headers                 = optional(list(string))<br/>      cookies = object({<br/>        forward           = string<br/>        whitelisted_names = optional(list(string))<br/>      })<br/>    }))<br/><br/>    allowed_methods           = optional(list(string), ["GET", "HEAD"])<br/>    cached_methods            = optional(list(string), ["GET", "HEAD"])<br/>    compress                  = optional(bool, true)<br/>    field_level_encryption_id = optional(string)<br/>    viewer_protocol_policy    = optional(string, "redirect-to-https")<br/>    smooth_streaming          = optional(bool)<br/>    trusted_key_groups        = optional(list(string))<br/>    trusted_signers           = optional(list(string))<br/><br/>    min_ttl     = optional(number)<br/>    default_ttl = optional(number)<br/>    max_ttl     = optional(number)<br/><br/>    lambda_function_associations = optional(list(object({<br/>      event_type   = optional(string, "viewer-request")<br/>      lambda_arn   = string<br/>      include_body = optional(bool, false)<br/>    })))<br/>    function_associations = optional(list(object({<br/>      event_type   = optional(string, "viewer-request")<br/>      function_arn = string<br/>    })))<br/>  }))</pre> | `[]` | no |
| <a name="input_origin_groups"></a> [origin\_groups](#input\_origin\_groups) | (optional) Origin groups for failover between two origins.<br/><br/>Each group gives CloudFront a primary and a secondary origin: a request that gets one of<br/>`failover_status_codes` from the first member is retried against the second. Point a behavior at<br/>the group by using the group's `origin_id` as `default_origin_id` or as a behavior's<br/>`target_origin_id`.<br/><br/>Both `members` must be `origin_id`s of origins declared in `origins`, in priority order, and a<br/>group takes exactly two.<pre>hcl<br/>origin_groups = [<br/>  {<br/>    origin_id             = "failover-group"<br/>    failover_status_codes = [403, 404]<br/>    members               = ["own-bucket", "fallback-bucket"]<br/>  }<br/>]</pre> | <pre>list(object({<br/>    origin_id             = string<br/>    failover_status_codes = list(number)<br/>    members               = list(string)<br/>  }))</pre> | `[]` | no |
| <a name="input_price_class"></a> [price\_class](#input\_price\_class) | (optional) price class for the distribution | `string` | `"PriceClass_100"` | no |
| <a name="input_primary_hosted_zone"></a> [primary\_hosted\_zone](#input\_primary\_hosted\_zone) | (optional) Name of the primary hosted zone for DNS. e.g. primary\_hosted\_zone = example.org --> service.example.org. Required unless DNS is managed elsewhere: set it to null only when `create_cname` is false, `aliases` are given explicitly, and `acm_arn` is supplied, since each of those otherwise derives from the zone name. | `string` | `null` | no |
| <a name="input_restriction_locations"></a> [restriction\_locations](#input\_restriction\_locations) | (optional) locations to use in access restriction (whitelist or blacklist based on restriction\_type) | `list(string)` | `[]` | no |
| <a name="input_restriction_type"></a> [restriction\_type](#input\_restriction\_type) | (optional) type of restriction for CDN | `string` | `"none"` | no |
| <a name="input_ssl_support_method"></a> [ssl\_support\_method](#input\_ssl\_support\_method) | (optional) ssl support method (one of vip or sni-only) | `string` | `"sni-only"` | no |
| <a name="input_tags"></a> [tags](#input\_tags) | Extra tags | `map(string)` | `{}` | no |
| <a name="input_v2_logging"></a> [v2\_logging](#input\_v2\_logging) | (optional) enable v2 logging for the distribution | <pre>object({<br/>    s3_bucket_arn               = string<br/>    s3_prefix                   = optional(string, "cloudfront_access_logs")<br/>    suffix_path                 = optional(string, "/{accountid}/{distributionid}/{yyyy}/{MM}/{dd}/{HH}/")<br/>    output_format               = optional(string, "parquet")<br/>    enable_hive_compatible_path = optional(bool, true)<br/>    field_delimiter             = optional(string)<br/>    record_fields               = optional(list(string))<br/>  })</pre> | `null` | no |
| <a name="input_viewer_protocol_policy"></a> [viewer\_protocol\_policy](#input\_viewer\_protocol\_policy) | (optional) viewer protocol policy | `string` | `"redirect-to-https"` | no |
| <a name="input_waf_tier"></a> [waf\_tier](#input\_waf\_tier) | WAF tier classification tag value, written to the pbs:waf-tier tag. One of protected or read-only. Applied after var.tags, so it cannot be overridden through them. | `string` | `"protected"` | no |
| <a name="input_web_acl_id"></a> [web\_acl\_id](#input\_web\_acl\_id) | (optional) unique identifier that specifies the AWS WAF web ACL | `string` | `null` | no |

## Outputs

| Name | Description |
|------|-------------|
| <a name="output_arn"></a> [arn](#output\_arn) | ARN of the CloudFront distribution |
| <a name="output_default_cache_policy_id"></a> [default\_cache\_policy\_id](#output\_default\_cache\_policy\_id) | The default cache policy ID |
| <a name="output_domain_name"></a> [domain\_name](#output\_domain\_name) | One domain name that will resolve to this cdn. Might not be a valid alias. |
| <a name="output_id"></a> [id](#output\_id) | ID of the CloudFront distribution |
| <a name="output_oac_id"></a> [oac\_id](#output\_oac\_id) | ID of the origin access control |
| <a name="output_vpc_origins"></a> [vpc\_origins](#output\_vpc\_origins) | VPC origins created by this module, keyed by origin\_id |
