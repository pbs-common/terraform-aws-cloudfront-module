# PBS TF CloudFront module

## Installation

### Using the Repo Source

Use this URL for the source of the module. See the usage examples below for more details.

```hcl
github.com/pbs/terraform-aws-cloudfront-module?ref=x.y.z
```

### Alternative Installation Methods

More information can be found on these install methods and more in [the documentation here](./docs/general/install).

## Usage

This module creates a CloudFront distribution.

If configured to integrate with an S3 bucket (`s3_origin_config` set on an origin), the module's origin access control will be attached to that origin. Origins with `vpc_origin_config` are served from a private ALB, NLB or EC2 instance through a VPC origin the module creates (see [VPC origins](#vpc-origins)).

Integrate this module like so:

```hcl
module "cloudfront" {
  source = "github.com/pbs/terraform-aws-cloudfront-module?ref=x.y.z"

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

`x.y.z`

Note, however that subtrees can be altered as desired within repositories.

Further documentation on usage can be found [here](./docs).

Below is automatically generated documentation on this Terraform module using [terraform-docs][terraform-docs]

---

[terraform-docs]: https://github.com/terraform-docs/terraform-docs
