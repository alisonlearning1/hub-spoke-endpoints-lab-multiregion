locals {
  # Regional (non-AZ) DNS entry of each endpoint; strip the "*." on S3.
  endpoint_dns = {
    for svc, ep in aws_vpc_endpoint.this : svc => {
      name    = trimprefix(ep.dns_entry[0].dns_name, "*.")
      zone_id = ep.dns_entry[0].hosted_zone_id
    }
  }
}

# ---------------------------------------------------------------------------
# Route 53 is global: one PHZ per Singapore service name, associated with the
# spoke VPCs in ALL regions. e.g. inside the Tokyo VPC,
# ssm.ap-southeast-1.amazonaws.com -> hub vpce-ssm private IPs.
# ---------------------------------------------------------------------------
resource "aws_route53_zone" "endpoint" {
  for_each = toset(var.endpoint_services)
  name     = "${each.key}.${var.hub_region}.amazonaws.com"
  comment  = "Points ${each.key} (${var.hub_region}) at the shared hub endpoint"

  dynamic "vpc" {
    for_each = var.spokes
    content {
      vpc_id     = local.spoke_vpc_id[vpc.key]
      vpc_region = vpc.value.region # cross-region association
    }
  }
}

resource "aws_route53_record" "apex" {
  for_each = toset(var.endpoint_services)
  zone_id  = aws_route53_zone.endpoint[each.key].zone_id
  name     = aws_route53_zone.endpoint[each.key].name
  type     = "A"

  alias {
    name                   = local.endpoint_dns[each.key].name
    zone_id                = local.endpoint_dns[each.key].zone_id
    evaluate_target_health = false
  }
}

# Bucket-style S3 hostnames: <bucket>.s3.ap-southeast-1.amazonaws.com
resource "aws_route53_record" "s3_wildcard" {
  count   = contains(var.endpoint_services, "s3") ? 1 : 0
  zone_id = aws_route53_zone.endpoint["s3"].zone_id
  name    = "*.${aws_route53_zone.endpoint["s3"].name}"
  type    = "A"

  alias {
    name                   = local.endpoint_dns["s3"].name
    zone_id                = local.endpoint_dns["s3"].zone_id
    evaluate_target_health = false
  }
}
