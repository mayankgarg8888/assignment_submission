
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

variable "role_c_name" {
  type        = string
  default     = "roleC"
}

variable "protected_bucket_name" {
  type        = string
  default     = "my-protected-app-data-bucket"
}

variable "tags" {
  type        = map(string)
  default = {
    ManagedBy   = "Terraform"
    Environment = "prod"
  }
}
