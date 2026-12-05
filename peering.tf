# ---------------------------------------------------------------------------
# Hub side of each peering. The spoke module creates the request in the
# spoke's region; the hub accepts it here in Singapore. auto_accept on the
# requester only works same-region, so we always accept explicitly.
# ---------------------------------------------------------------------------
locals {
  # Only the specific outputs we need. Referencing the whole module object
  # would make the hub depend on the spoke instances and create a cycle.
  spoke_peering_id = {
    spoke1 = module.spoke1.peering_id
    spoke2 = module.spoke2.peering_id
    spoke3 = module.spoke3.peering_id
  }
  spoke_vpc_id = {
    spoke1 = module.spoke1.vpc_id
    spoke2 = module.spoke2.vpc_id
    spoke3 = module.spoke3.vpc_id
  }
}

resource "aws_vpc_peering_connection_accepter" "hub" {
  for_each                  = var.spokes
  vpc_peering_connection_id = local.spoke_peering_id[each.key]
  auto_accept               = true
  tags                      = { Name = "${each.key}-to-hub" }
}

# Return path: hub -> each spoke CIDR via that spoke's peering connection
resource "aws_route" "hub_to_spoke" {
  for_each                  = var.spokes
  route_table_id            = aws_route_table.hub.id
  destination_cidr_block    = each.value.cidr
  vpc_peering_connection_id = aws_vpc_peering_connection_accepter.hub[each.key].id
}
