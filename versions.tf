terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 5.40, < 7.0"
    }
    random = {
      source  = "hashicorp/random"
      version = ">= 3.5"
    }
  }
}

locals {
  default_tags = {
    Project   = "hub-spoke-endpoints-lab-multiregion"
    ManagedBy = "terraform"
  }
}

# Hub region (Singapore) - default provider. Hub VPC, endpoints, S3, IAM,
# SSM activation, peering accepters all live here.
provider "aws" {
  region = var.hub_region
  default_tags { tags = local.default_tags }
}

# Spoke 1 - same region as the hub
provider "aws" {
  alias  = "spoke1"
  region = var.spokes.spoke1.region
  default_tags { tags = local.default_tags }
}

# Spoke 2 - Tokyo
provider "aws" {
  alias  = "spoke2"
  region = var.spokes.spoke2.region
  default_tags { tags = local.default_tags }
}

# Spoke 3 - Ireland
provider "aws" {
  alias  = "spoke3"
  region = var.spokes.spoke3.region
  default_tags { tags = local.default_tags }
}
