# WireGuard is the only port open to the internet, in the BEFORE and AFTER states.
resource "aws_security_group" "gateway" {
  name        = "pfa-gateway"
  description = "Cloud gateway"
  vpc_id      = aws_vpc.site.id
  tags        = { Name = "pfa-gateway" }
}

resource "aws_vpc_security_group_ingress_rule" "gateway_wireguard" {
  security_group_id = aws_security_group.gateway.id
  description       = "WireGuard"
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "udp"
  from_port         = 51820
  to_port           = 51820
}

resource "aws_vpc_security_group_ingress_rule" "gateway_from_private" {
  security_group_id = aws_security_group.gateway.id
  description       = "BEFORE: anything from the private subnet"
  cidr_ipv4         = local.private_cidr
  ip_protocol       = "-1"
}

resource "aws_vpc_security_group_egress_rule" "gateway_out" {
  security_group_id = aws_security_group.gateway.id
  description       = "BEFORE: anything out"
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
}

# BEFORE state: trusts every machine of both sites. Sprint 6 narrows this down.
resource "aws_security_group" "app" {
  name        = "pfa-app"
  description = "HR application and database"
  vpc_id      = aws_vpc.site.id
  tags        = { Name = "pfa-app" }
}

resource "aws_vpc_security_group_ingress_rule" "app_in" {
  for_each = {
    cloud  = local.vpc_cidr
    local  = local.local_site
    tunnel = local.tunnel_cidr
  }

  security_group_id = aws_security_group.app.id
  description       = "BEFORE: anything from ${each.key}"
  cidr_ipv4         = each.value
  ip_protocol       = "-1"
}

resource "aws_vpc_security_group_egress_rule" "app_out" {
  security_group_id = aws_security_group.app.id
  description       = "BEFORE: anything out"
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
}
