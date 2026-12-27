locals {
  vpc_cidr     = "10.20.0.0/16"
  public_cidr  = "10.20.1.0/24"
  private_cidr = "10.20.2.0/24"
  local_site   = "10.10.0.0/16"
  admin_zone   = "10.10.30.0/24" # the only local zone allowed to SSH into the cloud (AFTER)
  tunnel_cidr  = "10.99.0.0/30"
  zone         = "eu-north-1a"
}

resource "aws_vpc" "site" {
  cidr_block           = local.vpc_cidr
  enable_dns_hostnames = true
  tags                 = { Name = "pfa-vpc" }
}

resource "aws_internet_gateway" "site" {
  vpc_id = aws_vpc.site.id
  tags   = { Name = "pfa-internet" }
}

resource "aws_subnet" "public" {
  vpc_id            = aws_vpc.site.id
  cidr_block        = local.public_cidr
  availability_zone = local.zone
  tags              = { Name = "pfa-public" }
}

resource "aws_subnet" "private" {
  vpc_id            = aws_vpc.site.id
  cidr_block        = local.private_cidr
  availability_zone = local.zone
  tags              = { Name = "pfa-private" }
}

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.site.id
  tags   = { Name = "pfa-public" }

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.site.id
  }
}

# Everything leaving the private subnet goes through the gateway:
# to the internet (NAT) and to the local site (tunnel).
resource "aws_route_table" "private" {
  vpc_id = aws_vpc.site.id
  tags   = { Name = "pfa-private" }

  route {
    cidr_block           = "0.0.0.0/0"
    network_interface_id = aws_network_interface.gateway.id
  }
}

resource "aws_route_table_association" "public" {
  subnet_id      = aws_subnet.public.id
  route_table_id = aws_route_table.public.id
}

resource "aws_route_table_association" "private" {
  subnet_id      = aws_subnet.private.id
  route_table_id = aws_route_table.private.id
}

# Leave the VPC's built-in group without any rule, so nothing can rely on it.
resource "aws_default_security_group" "unused" {
  vpc_id = aws_vpc.site.id
  tags   = { Name = "pfa-unused" }
}
