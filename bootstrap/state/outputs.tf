output "state_bucket_name" {
  description = "Name of the shared OpenTofu state bucket."
  value       = var.state_bucket_name
}

output "state_bucket_region" {
  description = "AWS region of the shared OpenTofu state bucket."
  value       = var.aws_region
}
