output "vpc_id" {
  description = "Spoke VPC ID"
  value       = aws_vpc.this.id
}

output "peering_id" {
  description = "Peering connection ID (requester side)"
  value       = aws_vpc_peering_connection.to_hub.id
}

output "instance_id" {
  description = "EC2 instance ID"
  value       = aws_instance.this.id
}
