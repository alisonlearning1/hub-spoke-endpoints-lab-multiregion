# ---------------------------------------------------------------------------
# One module call per spoke. Terraform cannot pick a provider inside
# for_each, so each region gets its own provider alias and module block.
# ---------------------------------------------------------------------------
locals {
  # Everything a spoke instance must wait for before first boot, so the SSM
  # Agent finds DNS, routes and (for remote spokes) the activation ready.
  spoke_instance_wait_for = concat(
    [for r in aws_route53_record.apex : r.id],
    [for r in aws_route53_record.s3_wildcard : r.id],
    [for r in aws_route.hub_to_spoke : r.id],
    [for r in aws_vpc_security_group_ingress_rule.hub_https_from_spokes : r.id],
    [aws_iam_role_policy_attachment.ec2_ssm_core.id],
  )

  hybrid_activation = {
    id     = aws_ssm_activation.remote_spokes.id
    code   = aws_ssm_activation.remote_spokes.activation_code
    region = var.hub_region
  }
}

# Singapore spoke: normal EC2 managed node (i-xxxxxxxx)
module "spoke1" {
  source    = "./modules/spoke"
  providers = { aws = aws.spoke1 }

  name                = "spoke1"
  instance_name       = "private-instance01"
  cidr                = var.spokes.spoke1.cidr
  subnet_cidr         = var.spokes.spoke1.subnet_cidr
  az                  = var.spokes.spoke1.az
  instance_ip         = var.spokes.spoke1.instance_ip
  instance_type       = var.instance_type
  instance_profile    = aws_iam_instance_profile.ec2.name
  hub_vpc_id          = aws_vpc.hub.id
  hub_cidr            = var.hub_cidr
  hub_region          = var.hub_region
  accepted_peering_id = aws_vpc_peering_connection_accepter.hub["spoke1"].id
  hybrid_activation   = null
  wait_for            = local.spoke_instance_wait_for
}

# Tokyo spoke: hybrid node in Singapore SSM (mi-xxxxxxxx)
module "spoke2" {
  source    = "./modules/spoke"
  providers = { aws = aws.spoke2 }

  name                = "spoke2"
  instance_name       = "private-instance02"
  cidr                = var.spokes.spoke2.cidr
  subnet_cidr         = var.spokes.spoke2.subnet_cidr
  az                  = var.spokes.spoke2.az
  instance_ip         = var.spokes.spoke2.instance_ip
  instance_type       = var.instance_type
  instance_profile    = aws_iam_instance_profile.ec2.name
  hub_vpc_id          = aws_vpc.hub.id
  hub_cidr            = var.hub_cidr
  hub_region          = var.hub_region
  accepted_peering_id = aws_vpc_peering_connection_accepter.hub["spoke2"].id
  hybrid_activation   = local.hybrid_activation
  wait_for            = local.spoke_instance_wait_for
}

# Ireland spoke: hybrid node in Singapore SSM (mi-xxxxxxxx)
module "spoke3" {
  source    = "./modules/spoke"
  providers = { aws = aws.spoke3 }

  name                = "spoke3"
  instance_name       = "private-instance03"
  cidr                = var.spokes.spoke3.cidr
  subnet_cidr         = var.spokes.spoke3.subnet_cidr
  az                  = var.spokes.spoke3.az
  instance_ip         = var.spokes.spoke3.instance_ip
  instance_type       = var.instance_type
  instance_profile    = aws_iam_instance_profile.ec2.name
  hub_vpc_id          = aws_vpc.hub.id
  hub_cidr            = var.hub_cidr
  hub_region          = var.hub_region
  accepted_peering_id = aws_vpc_peering_connection_accepter.hub["spoke3"].id
  hybrid_activation   = local.hybrid_activation
  wait_for            = local.spoke_instance_wait_for
}
