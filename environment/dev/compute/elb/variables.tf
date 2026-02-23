variable "target_group_port" {
  description = "The port on the EKS pods that the target group will route traffic to. For kubernetes-dashboard, this is 443."
  type        = number
  default     = 443
}

variable "health_check_path" {
  description = "The path for the ALB to perform health checks on the EKS pods."
  type        = string
  default     = "/"
}
