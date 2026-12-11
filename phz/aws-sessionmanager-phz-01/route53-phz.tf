# #############################################################
# # Route 53 Private Hosted Zone for VPC Endpoints
# #############################################################

# # Private hosted zone for SSM
# resource "aws_route53_zone" "ssm" {
#   name = "ssm.${var.region}.amazonaws.com"

#   vpc {
#     vpc_id = aws_vpc.frontend_vpc.id
#   }
#   vpc {
#     vpc_id = aws_vpc.backend_vpc.id
#   }

#   tags = {
#     Name        = "${var.frontend_prefix}-ssm-zone"
#     environment = var.frontend_environment
#   }
# }

# # Private hosted zone for SSM Messages
# resource "aws_route53_zone" "ssm_messages" {
#   name = "ssmmessages.${var.region}.amazonaws.com"

#   vpc {
#     vpc_id = aws_vpc.frontend_vpc.id
#   }
#    vpc {
#     vpc_id = aws_vpc.backend_vpc.id
#   }

#   tags = {
#     Name        = "${var.frontend_prefix}-ssm-messages-zone"
#     environment = var.frontend_environment
#   }
# }

# # Private hosted zone for EC2 Messages
# resource "aws_route53_zone" "ec2_messages" {
#   name = "ec2messages.${var.region}.amazonaws.com"

#   vpc {
#     vpc_id = aws_vpc.frontend_vpc.id
#   }
#     vpc {
#     vpc_id = aws_vpc.backend_vpc.id
#   }

#   tags = {
#     Name        = "${var.frontend_prefix}-ec2-messages-zone"
#     environment = var.frontend_environment
#   }
# }

# # DNS records for VPC endpoints
# resource "aws_route53_record" "ssm_endpoint" {
#   zone_id = aws_route53_zone.ssm.zone_id
#   name    = "ssm.${var.region}.amazonaws.com"
#   type    = "A"

#   alias {
#     name                   = aws_vpc_endpoint.ssm.dns_entry[0].dns_name
#     zone_id                = aws_vpc_endpoint.ssm.dns_entry[0].hosted_zone_id
#     evaluate_target_health = false
#   }
# }

# resource "aws_route53_record" "ssm_messages_endpoint" {
#   zone_id = aws_route53_zone.ssm_messages.zone_id
#   name    = "ssmmessages.${var.region}.amazonaws.com"
#   type    = "A"

#   alias {
#     name                   = aws_vpc_endpoint.ssm_messages.dns_entry[0].dns_name
#     zone_id                = aws_vpc_endpoint.ssm_messages.dns_entry[0].hosted_zone_id
#     evaluate_target_health = false
#   }
# }

# resource "aws_route53_record" "ec2_messages_endpoint" {
#   zone_id = aws_route53_zone.ec2_messages.zone_id
#   name    = "ec2messages.${var.region}.amazonaws.com"
#   type    = "A"

#   alias {
#     name                   = aws_vpc_endpoint.ec2_messages.dns_entry[0].dns_name
#     zone_id                = aws_vpc_endpoint.ec2_messages.dns_entry[0].hosted_zone_id
#     evaluate_target_health = false
#   }
# }