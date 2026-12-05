variable "hub_region" {
  description = "Region of the single shared hub (endpoints, S3 bucket, SSM)."
  type        = string
  default     = "ap-southeast-1"
}

variable "hub_cidr" {
  description = "CIDR of the hub VPC."
  type        = string
  default     = "10.0.0.0/16"
}

variable "hub_subnets" {
  description = "Hub subnets for the endpoint ENIs (one per AZ)."
  type = map(object({
    cidr = string
    az   = string
  }))
  default = {
    a = { cidr = "10.0.1.0/24", az = "ap-southeast-1a" }
    b = { cidr = "10.0.2.0/24", az = "ap-southeast-1b" }
  }
}

variable "spokes" {
  description = <<-EOT
    The three spokes. Keys are fixed (spoke1, spoke2, spoke3) because each one
    needs its own provider block in versions.tf and module block in spokes.tf.
    Change regions, CIDRs and IPs freely; CIDRs must not overlap.
  EOT
  type = map(object({
    region      = string
    cidr        = string
    subnet_cidr = string
    az          = string
    instance_ip = string
  }))
  default = {
    spoke1 = {
      region      = "ap-southeast-1" # Singapore
      cidr        = "10.10.0.0/16"
      subnet_cidr = "10.10.1.0/24"
      az          = "ap-southeast-1a"
      instance_ip = "10.10.1.201"
    }
    spoke2 = {
      region      = "ap-northeast-1" # Tokyo
      cidr        = "172.16.0.0/16"
      subnet_cidr = "172.16.1.0/24"
      az          = "ap-northeast-1a"
      instance_ip = "172.16.1.201"
    }
    spoke3 = {
      region      = "eu-west-1" # Ireland
      cidr        = "192.168.0.0/16"
      subnet_cidr = "192.168.1.0/24"
      az          = "eu-west-1a"
      instance_ip = "192.168.1.201"
    }
  }

  validation {
    condition     = toset(keys(var.spokes)) == toset(["spoke1", "spoke2", "spoke3"])
    error_message = "spokes must have exactly the keys spoke1, spoke2 and spoke3."
  }
}

variable "endpoint_services" {
  description = "AWS services exposed through the shared interface endpoints in the hub."
  type        = list(string)
  default     = ["ssm", "ec2messages", "ssmmessages", "s3"]
}

variable "instance_type" {
  description = "EC2 instance type for the private test instances."
  type        = string
  default     = "t3.micro"
}

variable "bucket_prefix" {
  description = "Prefix for the lab S3 bucket (in the hub region)."
  type        = string
  default     = "hellocloud-lab"
}

variable "lock_bucket_to_endpoint" {
  description = "If true, the instance role can only GetObject through the hub S3 interface endpoint."
  type        = bool
  default     = true
}
