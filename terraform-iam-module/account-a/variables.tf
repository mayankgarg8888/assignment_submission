variable "account_a_id" {
  type        = string
  default     = "000000000000"
}

variable "account_b_id" {
  type        = string
  default     = "111111111111"
}

variable "role_b_name" {
  type        = string
  default     = "roleB"
}

# ---------------------------------------------------------------------------
variable "group1_name" {
  type        = string
  default     = "group1"
}

variable "group2_name" {
  type        = string
  default     = "group2"
}

variable "group2_users" {
  type        = list(string)
  default     = ["alice", "bob"]

  validation {
    condition     = length(var.group2_users) == 2
    error_message = "group2_users must contain exactly 2 user names."
  }
}

variable "role_a_name" {
  type        = string
  default     = "roleA"
}

variable "role_a_trusted_arns" {
  type        = list(string)
  default     = ["arn:aws:iam::000000000000:root"]
}

variable "tags" {
  description = "Tags applied to every IAM resource in Account A."
  type        = map(string)
  default = {
    ManagedBy   = "Terraform"
    Environment = "prod"
  }
}
