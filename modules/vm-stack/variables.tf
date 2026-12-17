variable "environment" {
  description = "Environment name used in resource names and tags."
  type        = string
}

variable "vpc_cidr" {
  description = "IPv4 CIDR range for the VPC."
  type        = string

  validation {
    condition     = can(cidrhost(var.vpc_cidr, 0))
    error_message = "vpc_cidr must be a valid IPv4 CIDR range."
  }
}

variable "private_subnet_cidr" {
  description = "IPv4 CIDR range for the private subnet."
  type        = string

  validation {
    condition     = can(cidrhost(var.private_subnet_cidr, 0))
    error_message = "private_subnet_cidr must be a valid IPv4 CIDR range."
  }
}

variable "public_subnet_cidr" {
  description = "IPv4 CIDR range for the public subnet."
  type        = string

  validation {
    condition     = can(cidrhost(var.public_subnet_cidr, 0))
    error_message = "public_subnet_cidr must be a valid IPv4 CIDR range."
  }
}

variable "ssh_source_cidr" {
  description = "Public IPv4 address permitted to SSH; must be a /32."
  type        = string

  validation {
    condition = (
      can(cidrhost(var.ssh_source_cidr, 0)) &&
      try(split("/", var.ssh_source_cidr)[1] == "32", false)
    )
    error_message = "ssh_source_cidr must be one IPv4 address with a /32 mask."
  }
}

variable "ssh_public_key" {
  description = "Public SSH key registered with EC2."
  type        = string
}

variable "availability_zone" {
  description = "Optional availability zone; blank selects the first available zone."
  type        = string
  default     = ""
}

variable "linux_user_data" {
  description = "cloud-init user_data script"
  type        = string
  default     = null
 }

variable "enable_ssm_endpoints" {
  description = "Create billable SSM interface endpoints."
  type        = bool
  default     = false
}

variable "servers" {
  description = "VM definitions with environment-specific AMI IDs and selected template data."
  type = list(object({
    key                         = string
    variant                     = string
    instances                   = list(number)
    ami_id                      = string
    ssh_key_name                = optional(string)
    associate_public_ip_address = optional(bool, false)
    iam_instance_profile        = optional(string)
    template = object({
      server_type   = string
      internal_type = string
      roles         = list(string)
      instance_type = string
      is_windows    = bool
      root_volume = object({
        size_gb     = number
        volume_type = string
      })
    })
  }))

  validation {
    condition = (
      length(distinct([for server in var.servers : server.key])) == length(var.servers) &&
      alltrue([
        for server in var.servers :
        alltrue([for instance in server.instances : instance >= 1 && instance <= 99])
      ])
    )
    error_message = "Server keys must be unique and instance numbers must be from 1 through 99."
  }
}
