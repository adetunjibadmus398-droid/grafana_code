output "ecs_instance_profile_name" {
  description = "ECS EC2 instance profile name"
  value       = aws_iam_instance_profile.ecs_instance.name
}

output "ecs_instance_profile_arn" {
  description = "ECS EC2 instance profile ARN"
  value       = aws_iam_instance_profile.ecs_instance.arn
}

output "ecs_task_execution_role_arn" {
  description = "ECS task execution role ARN"
  value       = aws_iam_role.ecs_task_execution.arn
}

output "ecs_task_role_arn" {
  description = "ECS task role ARN"
  value       = aws_iam_role.ecs_task.arn
}
