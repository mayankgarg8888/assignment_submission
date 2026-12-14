resource "aws_iam_group" "ci_group" {
  name = "ci-pipeline"
}

resource "aws_iam_group_membership" "ci_group" {
  name  = "ci-pipeline-membership"
  group = aws_iam_group.ci_group.name
  users = [aws_iam_user.group1_users["ci"].name]
}

resource "aws_iam_policy" "ci_pipeline" {
  name        = "CIPipelineLeastPrivilege"
  description = "Least-privilege policy for the ci user: ECR push, ECS deploy, S3 read-only."
  policy      = file("${path.module}/ci_policy.json")

  tags = merge(var.tags, {
    Name    = "CIPipelineLeastPrivilege"
    Purpose = "CI pipeline – ECR push, ECS deploy, S3 read"
  })
}

resource "aws_iam_group_policy_attachment" "ci_pipeline" {
  group      = aws_iam_group.ci_group.name
  policy_arn = aws_iam_policy.ci_pipeline.arn
}

output "ci_pipeline_policy_arn" {
  description = "ARN of the least-privilege CI pipeline policy."
  value       = aws_iam_policy.ci_pipeline.arn
}
