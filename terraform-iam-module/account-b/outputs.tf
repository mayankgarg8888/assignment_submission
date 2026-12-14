
output "role_c_arn" {
  value       = aws_iam_role.role_c.arn
}

output "protected_bucket_name" {
  value       = aws_s3_bucket.protected.bucket
}

output "protected_bucket_arn" {
  value       = aws_s3_bucket.protected.arn
}
