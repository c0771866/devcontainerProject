locals {
  ssh_key_names = toset([
    for server in var.servers : server.ssh_key_name
    if try(trimspace(server.ssh_key_name) != "", false)
  ])
  instances = merge(
    {},
    [
      for server_key, server in {
        for server in var.servers : server.key => server
        } : {
        for instance_number in server.instances :
        "${server_key}-${instance_number}" => {
          server          = server
          instance_number = instance_number
        }
      }
    ]...
  )
  instance_tags = {
    for instance_key, instance in local.instances :
    instance_key => {
      Name        = "${upper(var.environment)}${upper(instance.server.template.internal_type)}${format("%02d", instance.instance_number)}"
      Environment = var.environment
      OSType      = instance.server.template.is_windows ? "windows" : "linux"
      Roles       = join(",", instance.server.template.roles)
    }
  }
}

module "iam" {
  source = "../iam"
}

resource "aws_iam_instance_profile" "ec2" {
  name = "ec2-role-instance-profile"
  role = module.iam.ec2_role_name
}

resource "aws_key_pair" "ssh" {
  for_each = local.ssh_key_names

  key_name   = each.value
  public_key = var.ssh_public_key
}

resource "aws_instance" "this" {
  for_each = local.instances

  ami                         = each.value.server.ami_id
  user_data                   = each.value.server.template.is_windows ? null : var.linux_user_data
  instance_type               = each.value.server.template.instance_type
  subnet_id                   = aws_subnet.public.id
  key_name                    = try(aws_key_pair.ssh[each.value.server.ssh_key_name].key_name, null)
  vpc_security_group_ids      = [aws_security_group.ssh.id]
  iam_instance_profile        = coalesce(each.value.server.iam_instance_profile, aws_iam_instance_profile.ec2.name)
  associate_public_ip_address = each.value.server.associate_public_ip_address
  monitoring                  = true

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 1
  }

  root_block_device {
    volume_size           = each.value.server.template.root_volume.size_gb
    volume_type           = each.value.server.template.root_volume.volume_type
    encrypted             = true
    delete_on_termination = true
  }

  tags        = local.instance_tags[each.key]
  volume_tags = local.instance_tags[each.key]

  lifecycle {
    precondition {
      condition = (
        can(regex("^ami-[0-9a-f]{8,17}$", each.value.server.ami_id)) &&
        (
          !each.value.server.associate_public_ip_address ||
          (
            try(trimspace(each.value.server.ssh_key_name) != "", false) &&
            length(var.ssh_public_key) > 0
          )
        )
      )
      error_message = "Each VM must provide a valid AMI and, when public SSH is enabled, an ssh_key_name and public SSH key."
    }
  }
}
