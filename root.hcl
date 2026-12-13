locals {
  aws_region   = get_env("AWS_REGION")
  environment  = upper(split("/", path_relative_to_include())[1])
  state_bucket = get_env("TF_STATE_BUCKET")
}

remote_state {
  backend = "s3"
  config = {
    bucket       = local.state_bucket
    key          = "${path_relative_to_include()}/terraform.tfstate"
    region       = local.aws_region
    encrypt      = true
    use_lockfile = true
  }
}

generate "aws_provider" {
  path      = "provider.tf"
  if_exists = "overwrite_terragrunt"
  contents  = <<-EOF
    provider "aws" {
      region = "${local.aws_region}"

      default_tags {
        tags = {
          ManagedBy   = "OpenTofu"
          IaC         = "Terragrunt"
          Environment = "${local.environment}"
        }
      }
    }
  EOF
}
