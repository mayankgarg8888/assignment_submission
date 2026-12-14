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

resource "aws_iam_user" "group1_users" {
  for_each = toset(["engine", "ci"])

  name          = each.key
  force_destroy = true # allows deletion even if user has non-Terraform resources

  tags = merge(var.tags, {
    Name   = each.key
    Group  = var.group1_name
    Access = "programmatic-only"
  })
}

resource "aws_iam_group" "group1" {
  name = var.group1_name
}

resource "aws_iam_group_membership" "group1" {
  name  = "${var.group1_name}-membership"
  group = aws_iam_group.group1.name
  users = [for u in aws_iam_user.group1_users : u.name]
}

resource "aws_iam_group_policy" "group1_deny_console" {
  name  = "DenyConsoleAccess"
  group = aws_iam_group.group1.name

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "AllowProgrammaticAccess"
        Effect = "Allow"
        Action = "*"
        Resource = "*"
      },
      {
        Sid    = "DenyConsoleAndPasswordOperations"
        Effect = "Deny"
        Action = [
          "iam:CreateVirtualMFADevice",
          "iam:EnableMFADevice",
          "iam:DeactivateMFADevice",
          "iam:DeleteVirtualMFADevice",
          "iam:ResyncMFADevice",
          "iam:CreateLoginProfile",
          "iam:UpdateLoginProfile",
          "iam:DeleteLoginProfile",
          "iam:GetLoginProfile",
          "signin:*"
        ]
        Resource = "*"
      }
    ]
  })
}

resource "aws_iam_access_key" "group1_users" {
  for_each = aws_iam_user.group1_users

  user = each.value.name
}

resource "aws_iam_user" "group2_users" {
  for_each = toset(var.group2_users)

  name          = each.key
  force_destroy = true

  tags = merge(var.tags, {
    Name   = each.key
    Group  = var.group2_name
    Access = "console-and-cli"
  })
}

resource "aws_iam_user_login_profile" "group2_users" {
  for_each = aws_iam_user.group2_users

  user                    = each.value.name
  password_reset_required = true
}

resource "aws_iam_group" "group2" {
  name = var.group2_name
}

resource "aws_iam_group_membership" "group2" {
  name  = "${var.group2_name}-membership"
  group = aws_iam_group.group2.name
  users = [for u in aws_iam_user.group2_users : u.name]
}

resource "aws_iam_group_policy_attachment" "group2_admin" {
  group      = aws_iam_group.group2.name
  policy_arn = "arn:aws:iam::aws:policy/AdministratorAccess"
}

resource "aws_iam_access_key" "group2_users" {
  for_each = aws_iam_user.group2_users

  user = each.value.name
}

data "aws_iam_policy_document" "role_a_trust" {
  statement {
    sid     = "AllowAssumeRoleA"
    effect  = "Allow"
    actions = ["sts:AssumeRole"]

    principals {
      type        = "AWS"
      identifiers = var.role_a_trusted_arns
    }
  }
}

resource "aws_iam_role" "role_a" {
  name               = var.role_a_name
  assume_role_policy = data.aws_iam_policy_document.role_a_trust.json

  tags = merge(var.tags, {
    Name    = var.role_a_name
    Purpose = "Admin-minus-IAM"
  })
}

resource "aws_iam_role_policy_attachment" "role_a_admin" {
  role       = aws_iam_role.role_a.name
  policy_arn = "arn:aws:iam::aws:policy/AdministratorAccess"
}

resource "aws_iam_role_policy" "role_a_deny_iam" {
  name = "DenyAllIAMActions"
  role = aws_iam_role.role_a.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid      = "DenyIAM"
        Effect   = "Deny"
        Action   = "iam:*"
        Resource = "*"
      },
      {
        Sid      = "DenySTSAssumeRole"
        Effect   = "Deny"
        Action   = "sts:AssumeRole"
        Resource = "*"
      }
    ]
  })
}

data "aws_iam_policy_document" "role_b_trust" {
  statement {
    sid     = "AllowGroup1AndGroup2UsersToAssumeRoleB"
    effect  = "Allow"
    actions = ["sts:AssumeRole"]

    principals {
      type = "AWS"
      identifiers = concat(
        [for u in aws_iam_user.group1_users : u.arn],
        [for u in aws_iam_user.group2_users : u.arn]
      )
    }
  }
}

resource "aws_iam_role" "role_b" {
  name               = var.role_b_name
  assume_role_policy = data.aws_iam_policy_document.role_b_trust.json

  tags = merge(var.tags, {
    Name    = var.role_b_name
    Purpose = "Cross-account-assume-roleC"
  })
}

resource "aws_iam_role_policy" "role_b_assume_role_c" {
  name = "AssumeRoleCInAccountB"
  role = aws_iam_role.role_b.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "AssumeRoleC"
        Effect = "Allow"
        Action = "sts:AssumeRole"
        Resource = "arn:aws:iam::${var.account_b_id}:role/roleC"
      }
    ]
  })
}
