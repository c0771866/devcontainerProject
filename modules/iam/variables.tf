variable "ec2_role_name" {
  description = "The name of the IAM role for EC2 instances."
  type        = string
  default     = "ec2-role"
}

variable "ec2_role_policy_arn" {
  description = "The ARN of the IAM policy to attach to the EC2 role."
  type        = string
  default     = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}