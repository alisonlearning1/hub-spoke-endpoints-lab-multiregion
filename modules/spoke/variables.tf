variable "name" {
  description = "Spoke name, e.g. spoke2. Used in resource Name tags."
  type        = string
}

variable "instance_name" {
  description = "Name tag of the test instance, e.g. private-instance02."
  type        = string
}

variable "cidr" {
  description = "Spoke VPC CIDR. Must not overlap the hub or other spokes."
  type        = string
}

variable "subnet_cidr" {
  description = "Private subnet CIDR inside the spoke VPC."
  type        = string
}

variable "az" {
  description = "Availability Zone for the subnet (must be in this provider's region)."
  type        = string
}

variable "instance_ip" {
  description = "Fixed private IP of the test instance."
  type        = string
}

variable "instance_type" {
  description = "EC2 instance type."
  type        = string
}

variable "instance_profile" {
  description = "IAM instance profile name (IAM is global)."
  type        = string
}

variable "hub_vpc_id" {
  description = "Hub VPC ID (in hub_region)."
  type        = string
}

variable "hub_cidr" {
  description = "Hub VPC CIDR; the only destination this spoke routes to."
  type        = string
}

variable "hub_region" {
  description = "Region of the hub VPC (accepter side of the peering)."
  type        = string
}

variable "accepted_peering_id" {
  description = "Peering ID after the hub has accepted it. Routing waits for this."
  type        = string
}

variable "hybrid_activation" {
  description = <<-EOT
    null  = normal EC2 managed node in this spoke's own region (use when the
            spoke is in the hub region).
    object = register the instance with SSM in the hub region as a hybrid
            node (use when the spoke is in another region).
  EOT
  type = object({
    id     = string
    code   = string
    region = string
  })
  default = null
}

variable "wait_for" {
  description = "IDs of hub-side resources (DNS, routes) the instance must wait for."
  type        = list(string)
  default     = []
}
