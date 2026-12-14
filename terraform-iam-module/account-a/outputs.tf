output "group1_user_arns" {
  value       = { for k, v in aws_iam_user.group1_users : k => v.arn }
}

output "group2_user_arns" {
  value       = { for k, v in aws_iam_user.group2_users : k => v.arn }
}

output "group1_access_key_ids" {
  value       = { for k, v in aws_iam_access_key.group1_users : k => v.id }
}

output "group2_access_key_ids" {
  value       = { for k, v in aws_iam_access_key.group2_users : k => v.id }
}

output "group2_console_passwords" {
  value       = { for k, v in aws_iam_user_login_profile.group2_users : k => v.password }
  sensitive   = true
}

output "role_a_arn" {
  value       = aws_iam_role.role_a.arn
}

output "role_b_arn" {
  value       = aws_iam_role.role_b.arn
}
