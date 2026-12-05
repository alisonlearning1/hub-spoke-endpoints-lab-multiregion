# ---------------------------------------------------------------------------
# Spoke VPC: one private subnet. No IGW, no NAT.
# ---------------------------------------------------------------------------
resource "aws_vpc" "this" {
  cidr_block           = var.cidr
  enable_dns_support   = true # required for private hosted zones
  enable_dns_hostnames = true # required for private hosted zones
  tags                 = { Name = "${var.name}-vpc" }
}

resource "aws_subnet" "this" {
  vpc_id            = aws_vpc.this.id
  cidr_block        = var.subnet_cidr
  availability_zone = var.az
  tags              = { Name = "${var.name}-private-${substr(var.az, -1, 1)}" }
}

# ---------------------------------------------------------------------------
# Peering request from this spoke's region to the hub region.
# Same-region or inter-region: the hub accepts it (root peering.tf).
# ---------------------------------------------------------------------------
resource "aws_vpc_peering_connection" "to_hub" {
  vpc_id      = aws_vpc.this.id
  peer_vpc_id = var.hub_vpc_id
  peer_region = var.hub_region
  auto_accept = false # must be false when peer_region is set
  tags        = { Name = "${var.name}-to-hub" }
}

resource "aws_route_table" "this" {
  vpc_id = aws_vpc.this.id
  tags   = { Name = "${var.name}-rt" }
}

# Spoke -> hub CIDR only (no route to other spokes)
resource "aws_route" "to_hub" {
  route_table_id            = aws_route_table.this.id
  destination_cidr_block    = var.hub_cidr
  vpc_peering_connection_id = var.accepted_peering_id
}

resource "aws_route_table_association" "this" {
  subnet_id      = aws_subnet.this.id
  route_table_id = aws_route_table.this.id
}

# Instance SG: no inbound; HTTPS out to the hub only
resource "aws_security_group" "instance" {
  name        = "${var.name}-instance-sg"
  description = "Private instance: HTTPS out to hub endpoints only"
  vpc_id      = aws_vpc.this.id
  tags        = { Name = "${var.name}-instance-sg" }
}

resource "aws_vpc_security_group_egress_rule" "https_to_hub" {
  security_group_id = aws_security_group.instance.id
  cidr_ipv4         = var.hub_cidr
  ip_protocol       = "tcp"
  from_port         = 443
  to_port           = 443
  description       = "to hub endpoints"
}

# ---------------------------------------------------------------------------
# Test instance
# ---------------------------------------------------------------------------
data "aws_ssm_parameter" "al2023" {
  name = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
}

# Carries the hub-side dependencies into this module
resource "terraform_data" "wait" {
  input = var.wait_for
}

locals {
  # Remote-region spokes: re-register the SSM Agent with the HUB region.
  # Retries for ~5 minutes in case DNS or peering is still settling.
  hybrid_user_data = var.hybrid_activation == null ? null : <<-EOT
    #!/bin/bash
    set -u
    systemctl stop amazon-ssm-agent
    for i in $(seq 1 30); do
      if amazon-ssm-agent -register -y \
           -code "${var.hybrid_activation.code}" \
           -id "${var.hybrid_activation.id}" \
           -region "${var.hybrid_activation.region}"; then
        echo "SSM hybrid registration OK (attempt $i)"
        break
      fi
      echo "SSM hybrid registration failed (attempt $i), retrying in 10s"
      sleep 10
    done
    systemctl start amazon-ssm-agent
  EOT
}

resource "aws_instance" "this" {
  ami                         = data.aws_ssm_parameter.al2023.value
  instance_type               = var.instance_type
  subnet_id                   = aws_subnet.this.id
  private_ip                  = var.instance_ip
  associate_public_ip_address = false
  vpc_security_group_ids      = [aws_security_group.instance.id]
  iam_instance_profile        = var.instance_profile
  user_data                   = local.hybrid_user_data

  metadata_options {
    http_tokens = "required" # IMDSv2 only
  }

  tags = { Name = var.instance_name }

  depends_on = [
    terraform_data.wait,
    aws_route.to_hub,
    aws_route_table_association.this,
    aws_vpc_security_group_egress_rule.https_to_hub,
  ]
}
