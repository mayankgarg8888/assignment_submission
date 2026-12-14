terraform {
  required_version = ">= 1.3.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 5.0"
    }
  }
}

provider "aws" {
  region = "ap-south-1"

}

resource "aws_s3_bucket" "protected" {
  bucket = var.protected_bucket_name

  tags = merge(var.tags, {
    Name    = var.protected_bucket_name
    Purpose = "Protected app data – accessible only via roleC"
  })
}

resource "aws_s3_bucket_versioning" "protected" {
  bucket = aws_s3_bucket.protected.id
  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_public_access_block" "protected" {
  bucket                  = aws_s3_bucket.protected.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_server_side_encryption_configuration" "protected" {
  bucket = aws_s3_bucket.protected.id
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

data "aws_iam_policy_document" "role_c_trust" {
  statement {
    sid     = "AllowOnlyRoleBFromAccountA"
    effect  = "Allow"
    actions = ["sts:AssumeRole"]

    principals {
      type = "AWS"
      identifiers = [
        "arn:aws:iam::${var.account_a_id}:role/${var.role_b_name}"
      ]
    }

  }
}

resource "aws_iam_role" "role_c" {
  name               = var.role_c_name
  assume_role_policy = data.aws_iam_policy_document.role_c_trust.json

  tags = merge(var.tags, {
    Name    = var.role_c_name
    Purpose = "Full S3 access to ${var.protected_bucket_name} via cross-account assume"
  })
}

resource "aws_iam_role_policy" "role_c_s3_access" {
  name = "FullAccessToProtectedBucket"
  role = aws_iam_role.role_c.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "BucketLevelActions"
        Effect = "Allow"
        Action = [
          "s3:ListBucket",
          "s3:GetBucketLocation",
          "s3:GetBucketVersioning",
          "s3:ListBucketVersions",
          "s3:ListBucketMultipartUploads"
        ]
        Resource = "arn:aws:s3:::${var.protected_bucket_name}"
      },
      {
        Sid    = "ObjectLevelActions"
        Effect = "Allow"
        Action = [
          "s3:GetObject",
          "s3:GetObjectVersion",
          "s3:PutObject",
          "s3:DeleteObject",
          "s3:DeleteObjectVersion",
          "s3:RestoreObject",
          "s3:AbortMultipartUpload",
          "s3:ListMultipartUploadParts",
          "s3:GetObjectTagging",
          "s3:PutObjectTagging",
          "s3:DeleteObjectTagging"
        ]
        Resource = "arn:aws:s3:::${var.protected_bucket_name}/*"
      }
    ]
  })
}

resource "aws_s3_bucket_policy" "protected" {
  bucket = aws_s3_bucket.protected.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "DenyAllExceptRoleC"
        Effect = "Deny"
        Principal = "*"
        Action    = "s3:*"
        Resource = [
          "arn:aws:s3:::${var.protected_bucket_name}",
          "arn:aws:s3:::${var.protected_bucket_name}/*"
        ]
        Condition = {
          ArnNotLike = {
            "aws:PrincipalArn" = "arn:aws:iam::${var.account_b_id}:role/${var.role_c_name}"
          }
        }
      }
    ]
  })
}
