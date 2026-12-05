# ---------------------------------------------------------------------------
# S3 bucket (Singapore) + test object
# ---------------------------------------------------------------------------
resource "random_id" "suffix" {
  byte_length = 4
}

resource "aws_s3_bucket" "lab" {
  bucket        = "${var.bucket_prefix}-${random_id.suffix.hex}"
  force_destroy = true # lab only
}

resource "aws_s3_bucket_public_access_block" "lab" {
  bucket                  = aws_s3_bucket.lab.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_object" "hello" {
  bucket       = aws_s3_bucket.lab.id
  key          = "hellocloud.txt"
  content      = "Hello from S3 via the Singapore hub interface endpoint!\n"
  content_type = "text/plain"
}

# The instance role may only GetObject through the hub S3 endpoint -
# from Singapore, Tokyo or Ireland alike.
resource "aws_s3_bucket_policy" "lab" {
  count  = var.lock_bucket_to_endpoint ? 1 : 0
  bucket = aws_s3_bucket.lab.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Sid       = "LabRoleOnlyViaHubEndpoint"
      Effect    = "Deny"
      Principal = "*"
      Action    = "s3:GetObject"
      Resource  = "${aws_s3_bucket.lab.arn}/*"
      Condition = {
        StringEquals    = { "aws:PrincipalArn" = aws_iam_role.ec2.arn }
        StringNotEquals = { "aws:SourceVpce" = aws_vpc_endpoint.this["s3"].id }
      }
    }]
  })
  depends_on = [aws_s3_bucket_public_access_block.lab]
}

# ---------------------------------------------------------------------------
# EC2 role (IAM is global, so one role serves all three regions)
# ---------------------------------------------------------------------------
resource "aws_iam_role" "ec2" {
  name = "lab-ssm-ec2-role"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "ec2.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })
}

resource "aws_iam_role_policy_attachment" "ec2_ssm_core" {
  role       = aws_iam_role.ec2.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_role_policy" "ec2_s3_read" {
  name = "lab-s3-read"
  role = aws_iam_role.ec2.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      { Effect = "Allow", Action = ["s3:ListBucket"], Resource = aws_s3_bucket.lab.arn },
      { Effect = "Allow", Action = ["s3:GetObject"], Resource = "${aws_s3_bucket.lab.arn}/*" }
    ]
  })
}

resource "aws_iam_instance_profile" "ec2" {
  name = "lab-ssm-ec2-role"
  role = aws_iam_role.ec2.name
}

# ---------------------------------------------------------------------------
# Hybrid activation (Singapore). Tokyo and Ireland instances register with
# it so their SSM Agent talks to ssm.ap-southeast-1 instead of their own
# region. They appear in Singapore Fleet Manager as mi-xxxxxxxx nodes.
# ---------------------------------------------------------------------------
resource "aws_iam_role" "ssm_hybrid" {
  name = "lab-ssm-hybrid-role"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "ssm.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })
}

resource "aws_iam_role_policy_attachment" "ssm_hybrid_core" {
  role       = aws_iam_role.ssm_hybrid.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_ssm_activation" "remote_spokes" {
  name               = "lab-remote-spokes"
  description        = "Registers Tokyo and Ireland lab instances with Singapore SSM"
  iam_role           = aws_iam_role.ssm_hybrid.name
  registration_limit = 10 # 2 needed; spare for instance replacements
  # No expiration_date: AWS default is 24 hours. Instances register at first
  # boot, so re-apply (new activation) if you rebuild them after a day.
  depends_on = [aws_iam_role_policy_attachment.ssm_hybrid_core]
}
