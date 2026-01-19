output "backend_log_group_name" {
  description = "Backend CloudWatch log group name"
  value       = aws_cloudwatch_log_group.backend.name
}

output "frontend_log_group_name" {
  description = "Frontend CloudWatch log group name"
  value       = aws_cloudwatch_log_group.frontend.name
}

output "worker_log_group_name" {
  description = "Worker CloudWatch log group name"
  value       = aws_cloudwatch_log_group.worker.name
}

output "ecs_agent_log_group_name" {
  description = "ECS agent CloudWatch log group name"
  value       = aws_cloudwatch_log_group.ecs_agent.name
}
