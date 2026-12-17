include "root" {
  path = find_in_parent_folders("root.hcl")
}

terraform {
  source = "../../../../modules//vm-stack"
}

locals {
  environment = upper(split("/", path_relative_to_include())[1])
  resource_config = jsondecode(
    file("${get_terragrunt_dir()}/vms_dev.json")
  )
  vm_templates = jsondecode(
    file("${get_terragrunt_dir()}/../../../../configs/templates/vm_templates.json")
  )
  ssh_key_name = local.resource_config.infrastructure.aws.servers[0].ssh_key_name
  ssh_key_dir  = get_env("SSH_KEY_DIR", "/workspaces/projects/.ssh")
}

inputs = {
  environment          = local.environment
  vpc_cidr             = "10.80.0.0/16"
  private_subnet_cidr  = "10.80.1.0/24"
  public_subnet_cidr   = "10.80.2.0/24"
  availability_zone    = ""
  enable_ssm_endpoints = false
  ssh_source_cidr      = get_env("SSH_SOURCE_CIDR")
  linux_user_data      = file("${get_terragrunt_dir()}/../../../../configs/scripts/linux/setup.sh")
  ssh_public_key = file("${local.ssh_key_dir}/${local.ssh_key_name}.pub")
  servers = [
    for server in local.resource_config.infrastructure.aws.servers :
    merge(server, {
      template = local.vm_templates[server.variant]
    })
  ]
}
