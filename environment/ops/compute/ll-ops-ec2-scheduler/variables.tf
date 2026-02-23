variable "weekend_instance_ids" {
  description = "List of EC2 instance IDs to stop on weekends (Fri 5pm - Sun 8pm EST)"
  type        = list(string)
  #default     = ["i-0ac61be2a339fd517", "i-03bdcc0916574f36a", "i-05fadf4a66d710af7", "i-01d7a23310adc3e4c", "i-0352fbf1e5b4251fc", "i-0b9f05954d2438f8b","i-05eedc6a419748cb3", "i-0f1dcf5e78b2ddd06","i-0831b2bb930d8bda7", "i-08dc4ebbb7e46bcfa"]
  default     = ["i-0ac61be2a339fd517", "i-03bdcc0916574f36a", "i-05fadf4a66d710af7", "i-01d7a23310adc3e4c", "i-0352fbf1e5b4251fc", "i-05eedc6a419748cb3", "i-0f1dcf5e78b2ddd06"]
}

variable "weekday_afternoon_instance_ids" {
  description = "List of EC2 instance IDs to stop on weekday afternoons (Mon-Thu 2pm-8pm EST)"
  type        = list(string)
  default     = ["i-0ac61be2a339fd517", "i-03bdcc0916574f36a", "i-05fadf4a66d710af7", "i-01d7a23310adc3e4c", "i-0352fbf1e5b4251fc"]
}

variable "weekend_asg_names" {
  description = "List of ASG names to scale down on weekends (Fri 5pm - Sun 8pm EST)"
  type        = list(string)
  default     = ["eks-ll-dev-eks-01-spot-nodes-3ecd1841-8849-7a0d-6831-68a2ad81539d"]
}

variable "weekday_afternoon_asg_names" {
  description = "List of ASG names to scale down on weekday afternoons (Mon-Thu 2pm-8pm EST)"
  type        = list(string)
  default     = [] # Empty by default, add ASG names if needed
}

variable "lambda_function_name" {
  description = "Name of the Lambda function"
  type        = string
  default     = "ll-ops-ec2-scheduler"
}

variable "upload_to_s3" {
  description = "Whether to upload Lambda code to S3 bucket"
  type        = bool
  default     = false
}

variable "s3_bucket_name" {
  description = "S3 bucket name for Lambda code (required if upload_to_s3 is true)"
  type        = string
  default     = ""
}