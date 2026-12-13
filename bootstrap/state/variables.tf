variable "aws_region" {
  description = "AWS region in which to create the shared state bucket."
  type        = string
}

variable "expected_account_id" {
  description = "AWS account ID allowed to own the shared state bucket."
  type        = string

  validation {
    condition     = can(regex("^[0-9]{12}$", var.expected_account_id))
    error_message = "expected_account_id must be a 12-digit AWS account ID."
  }
}

variable "state_bucket_name" {
  description = "Globally unique name for the shared OpenTofu state bucket."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9][a-z0-9.-]{1,61}[a-z0-9]$", var.state_bucket_name))
    error_message = "state_bucket_name must be 3-63 characters, use lowercase letters, digits, dots, or hyphens, and start and end with a letter or digit."
  }
}

variable "tags" {
  description = "Additional tags to apply to the state bucket."
  type        = map(string)
  default     = {}
}
