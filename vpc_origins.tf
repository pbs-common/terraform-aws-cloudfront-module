resource "aws_cloudfront_vpc_origin" "vpc_origin" {
  for_each = local.vpc_origins

  vpc_origin_endpoint_config {
    # Origin IDs default to domain names, so keep dots and other punctuation out of the default name.
    name                   = each.value.name != null ? each.value.name : replace("${local.name}-${each.key}", "/[^A-Za-z0-9_-]/", "-")
    arn                    = each.value.arn
    http_port              = each.value.http_port
    https_port             = each.value.https_port
    origin_protocol_policy = each.value.origin_protocol_policy

    origin_ssl_protocols {
      items    = each.value.origin_ssl_protocols
      quantity = length(each.value.origin_ssl_protocols)
    }
  }

  tags = local.tags
}
