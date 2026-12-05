# ---------------------------------------------------------------------------
# Singapore hub VPC: the ONLY place with interface endpoints. No IGW, no NAT.
# ---------------------------------------------------------------------------
resource "aws_vpc" "hub" {
  cidr_block           = var.hub_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true
  tags                 = { Name = "hub-vpc" }
}

resource "aws_subnet" "hub" {
  for_each          = var.hub_subnets
  vpc_id            = aws_vpc.hub.id
  cidr_block        = each.value.cidr
  availability_zone = each.value.az
  tags              = { Name = "hub-endpoint-${each.key}" }
}

resource "aws_route_table" "hub" {
  vpc_id = aws_vpc.hub.id
  tags   = { Name = "hub-rt" }
}

resource "aws_route_table_association" "hub" {
  for_each       = aws_subnet.hub
  subnet_id      = each.value.id
  route_table_id = aws_route_table.hub.id
}

# Endpoint SG: HTTPS in from every spoke CIDR (all three regions)
resource "aws_security_group" "hub_endpoints" {
  name        = "hub-endpoint-sg"
  description = "HTTPS from spoke VPCs in all regions to shared interface endpoints"
  vpc_id      = aws_vpc.hub.id
  tags        = { Name = "hub-endpoint-sg" }
}

resource "aws_vpc_security_group_ingress_rule" "hub_https_from_spokes" {
  for_each          = var.spokes
  security_group_id = aws_security_group.hub_endpoints.id
  cidr_ipv4         = each.value.cidr
  ip_protocol       = "tcp"
  from_port         = 443
  to_port           = 443
  description       = "${each.key} (${each.value.region})"
}

resource "aws_vpc_security_group_egress_rule" "hub_all_out" {
  security_group_id = aws_security_group.hub_endpoints.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
}

# Shared interface endpoints. Private DNS OFF; spokes use the PHZs in dns.tf.
resource "aws_vpc_endpoint" "this" {
  for_each            = toset(var.endpoint_services)
  vpc_id              = aws_vpc.hub.id
  service_name        = "com.amazonaws.${var.hub_region}.${each.key}"
  vpc_endpoint_type   = "Interface"
  subnet_ids          = [for s in aws_subnet.hub : s.id]
  security_group_ids  = [aws_security_group.hub_endpoints.id]
  private_dns_enabled = false
  tags                = { Name = "vpce-${each.key}" }
}
