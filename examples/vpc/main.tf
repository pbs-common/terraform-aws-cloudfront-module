module "cloudfront" {
  source = "../.."

  primary_hosted_zone = var.primary_hosted_zone

  # The load balancer is internal, so CloudFront reaches it through a VPC origin.
  # origin_id is set because the service's domain name is not known until apply.
  origins = [{
    domain_name = module.service.domain_name
    origin_id   = "service"
    vpc_origin_config = {
      arn                      = module.service.lb_arn
      origin_protocol_policy   = "https-only"
      origin_keepalive_timeout = 5
      origin_read_timeout      = 30
    }
  }]

  organization = var.organization
  environment  = var.environment
  product      = var.product
  owner        = var.owner
  repo         = var.repo
}

module "service" {
  source = "github.com/pbs/terraform-aws-ecs-service-module?ref=12.0.7"

  name = "${var.product}-svc"

  hosted_zone = var.primary_hosted_zone
  lb_scheme   = "internal"

  organization = var.organization
  environment  = var.environment
  product      = var.product
  owner        = var.owner
  repo         = var.repo
}
