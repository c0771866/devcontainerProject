data "aws_availability_zones" "available" {
  state = "available"
}

data "aws_region" "current" {}

locals {
  availability_zone = var.availability_zone != "" ? var.availability_zone : data.aws_availability_zones.available.names[0]
  ssm_services      = var.enable_ssm_endpoints ? toset(["ssm", "ssmmessages"]) : toset([])
}

resource "aws_vpc" "this" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name = "${upper(var.environment)}VPC"
  }
}

resource "aws_subnet" "private" {
  vpc_id                  = aws_vpc.this.id
  cidr_block              = var.private_subnet_cidr
  availability_zone       = local.availability_zone
  map_public_ip_on_launch = false

  tags = {
    Name = "${upper(var.environment)}PRIVATESUBNET"
  }
}

resource "aws_internet_gateway" "this" {
  vpc_id = aws_vpc.this.id

  tags = {
    Name = "${upper(var.environment)}IGW"
  }
}

resource "aws_subnet" "public" {
  vpc_id                  = aws_vpc.this.id
  cidr_block              = var.public_subnet_cidr
  availability_zone       = local.availability_zone
  map_public_ip_on_launch = true

  tags = {
    Name = "${upper(var.environment)}PUBLICSUBNET"
  }
}

resource "aws_route_table" "private" {
  vpc_id = aws_vpc.this.id

  tags = {
    Name = "${upper(var.environment)}PRIVATERT"
  }
}

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.this.id

  tags = {
    Name = "${upper(var.environment)}PUBLICRT"
  }
}

resource "aws_route" "public_internet" {
  route_table_id         = aws_route_table.public.id
  destination_cidr_block = "0.0.0.0/0"
  gateway_id             = aws_internet_gateway.this.id
}

resource "aws_route_table_association" "private" {
  subnet_id      = aws_subnet.private.id
  route_table_id = aws_route_table.private.id
}

resource "aws_route_table_association" "public" {
  subnet_id      = aws_subnet.public.id
  route_table_id = aws_route_table.public.id
}

resource "aws_vpc_endpoint" "s3" {
  vpc_id            = aws_vpc.this.id
  service_name      = "com.amazonaws.${data.aws_region.current.region}.s3"
  vpc_endpoint_type = "Gateway"
  route_table_ids   = [aws_route_table.private.id, aws_route_table.public.id]

  tags = {
    Name = "${upper(var.environment)}S3ENDPOINT"
  }
}

resource "aws_security_group" "workload" {
  name_prefix = "${upper(var.environment)}WORKLOAD-"
  description = "Private workloads may reach S3 and optional SSM endpoints only"
  vpc_id      = aws_vpc.this.id

  tags = {
    Name = "${upper(var.environment)}WORKLOADSG"
  }

  egress {
    description     = "HTTPS to S3 through the gateway endpoint"
    from_port       = 443
    to_port         = 443
    protocol        = "tcp"
    prefix_list_ids = [aws_vpc_endpoint.s3.prefix_list_id]
  }
}

resource "aws_security_group" "ssh" {
  name_prefix = "${upper(var.environment)}SSH-"
  description = "SSH from the configured local source only"
  vpc_id      = aws_vpc.this.id

  tags = {
    Name = "${upper(var.environment)}SSHSG"
  }

  ingress {
    description = "SSH from the configured local source"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.ssh_source_cidr]
  }

  egress {
    description = "HTTP for OS package repositories"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    description = "HTTPS for OS package repositories and AWS APIs"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "aws_security_group" "ssm_endpoints" {
  count = var.enable_ssm_endpoints ? 1 : 0

  name_prefix = "${upper(var.environment)}SSM-"
  description = "HTTPS from the VPC to Systems Manager interface endpoints"
  vpc_id      = aws_vpc.this.id

  tags = {
    Name = "${upper(var.environment)}SSMSG"
  }
}

resource "aws_vpc_security_group_egress_rule" "ssm_endpoints" {
  for_each = local.ssm_services

  security_group_id            = aws_security_group.workload.id
  referenced_security_group_id = aws_security_group.ssm_endpoints[0].id
  from_port                    = 443
  to_port                      = 443
  ip_protocol                  = "tcp"
  description                  = "HTTPS to Systems Manager interface endpoints"

  tags = {
    Name = "${upper(var.environment)}${upper(each.key)}OUTBOUND"
  }
}

resource "aws_vpc_security_group_ingress_rule" "ssm_endpoints" {
  for_each = local.ssm_services

  security_group_id            = aws_security_group.ssm_endpoints[0].id
  referenced_security_group_id = aws_security_group.workload.id
  from_port                    = 443
  to_port                      = 443
  ip_protocol                  = "tcp"
  description                  = "HTTPS from private workloads"

  tags = {
    Name = "${upper(var.environment)}${upper(each.key)}INBOUND"
  }
}

resource "aws_vpc_endpoint" "ssm" {
  for_each = local.ssm_services

  vpc_id              = aws_vpc.this.id
  service_name        = "com.amazonaws.${data.aws_region.current.region}.${each.key}"
  vpc_endpoint_type   = "Interface"
  subnet_ids          = [aws_subnet.private.id]
  security_group_ids  = [aws_security_group.ssm_endpoints[0].id]
  private_dns_enabled = true

  tags = {
    Name = "${upper(var.environment)}${upper(each.key)}ENDPOINT"
  }
}
