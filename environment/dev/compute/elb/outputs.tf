output "alb_target_group_arn" {
  description = "The ARN of the EKS target group."
  value       = module.alb.target_groups["kubernetes-dashboard"].arn
}
