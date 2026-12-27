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

# AFTER (Sprint 5): the Finance portal's web port is reachable only through the gateway
# proxy, so the app cannot be opened by bypassing SSO. The database and ICMP stay open to
# both sites until Sprint 6 reduces every flow to the required list.
# The gateway host IP, not its security group: the gateway forwards the local
# site's traffic, and a referenced-SG rule would treat that forwarded traffic as
# coming from the gateway SG, letting the local site reach 8000 and bypass the
# proxy. The oauth2-proxy container is docker-masqueraded to the gateway host IP,
# so this /32 admits the proxy while the forwarded client traffic (real 10.10.x
# source) is dropped.
resource "aws_vpc_security_group_ingress_rule" "app_web_from_gateway" {
  security_group_id = aws_security_group.app.id
  description       = "Finance portal (8000), via the gateway proxy only"
  cidr_ipv4         = "${aws_network_interface.gateway.private_ip}/32"
  ip_protocol       = "tcp"
  from_port         = 8000
  to_port           = 8000
}

resource "aws_vpc_security_group_ingress_rule" "app_from_vpc" {
  security_group_id = aws_security_group.app.id
  description       = "Within the VPC (gateway proxy, NAT return traffic)"
  cidr_ipv4         = local.vpc_cidr
  ip_protocol       = "-1"
}

resource "aws_vpc_security_group_ingress_rule" "app_db" {
  for_each          = { local = local.local_site, tunnel = local.tunnel_cidr }
  security_group_id = aws_security_group.app.id
  description       = "PostgreSQL from ${each.key} (attacks A3/A4; closed in Sprint 6)"
  cidr_ipv4         = each.value
  ip_protocol       = "tcp"
  from_port         = 5432
  to_port           = 5432
}

resource "aws_vpc_security_group_ingress_rule" "app_icmp" {
  for_each          = { local = local.local_site, tunnel = local.tunnel_cidr }
  security_group_id = aws_security_group.app.id
  description       = "ICMP from ${each.key}"
  cidr_ipv4         = each.value
  ip_protocol       = "icmp"
  from_port         = -1
  to_port           = -1
}

# SSH for management/deployment. Kept open to the sites in Sprint 5; Sprint 6 restricts
# SSH to keys from the admin zone only.
resource "aws_vpc_security_group_ingress_rule" "app_ssh" {
  for_each          = { local = local.local_site, tunnel = local.tunnel_cidr }
  security_group_id = aws_security_group.app.id
  description       = "SSH from ${each.key} (restricted to admin in Sprint 6)"
  cidr_ipv4         = each.value
  ip_protocol       = "tcp"
  from_port         = 22
  to_port           = 22
}

resource "aws_vpc_security_group_egress_rule" "app_out" {
  security_group_id = aws_security_group.app.id
  description       = "BEFORE: anything out"
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
}
