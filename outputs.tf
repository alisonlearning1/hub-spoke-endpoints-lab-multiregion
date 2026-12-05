output "peering_ids" {
  description = "Hub <-> spoke peering connection IDs"
  value       = { for k, a in aws_vpc_peering_connection_accepter.hub : k => a.id }
}

output "endpoint_ids" {
  description = "Shared interface endpoint IDs in the Singapore hub"
  value       = { for k, e in aws_vpc_endpoint.this : k => e.id }
}

output "ec2_instance_ids" {
  description = "EC2 instance IDs (each in its own region)"
  value = {
    spoke1 = "${module.spoke1.instance_id} (${var.spokes.spoke1.region})"
    spoke2 = "${module.spoke2.instance_id} (${var.spokes.spoke2.region})"
    spoke3 = "${module.spoke3.instance_id} (${var.spokes.spoke3.region})"
  }
}

output "bucket_name" {
  description = "Lab S3 bucket (Singapore)"
  value       = aws_s3_bucket.lab.bucket
}

output "check_ssm_nodes" {
  description = "All three nodes should be Online in SINGAPORE: one i-..., two mi-..."
  value       = "aws ssm describe-instance-information --region ${var.hub_region} --query 'InstanceInformationList[].[InstanceId,PingStatus,IPAddress,ComputerName]' --output table"
}

output "test_commands" {
  description = "Run inside a session on any of the three instances"
  value       = <<-EOT
    getent hosts ssm.${var.hub_region}.amazonaws.com
    getent hosts ${aws_s3_bucket.lab.bucket}.s3.${var.hub_region}.amazonaws.com
    aws s3 cp s3://${aws_s3_bucket.lab.bucket}/hellocloud.txt - --region ${var.hub_region}
    curl -sS --max-time 5 https://www.google.com || echo "No internet - as expected"
  EOT
}
