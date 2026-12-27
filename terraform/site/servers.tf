# Fixed version, so that every rebuild gives the same servers.
data "aws_ami" "debian" {
  owners = ["136693071363"] # Debian

  filter {
    name   = "name"
    values = ["debian-13-amd64-20261217-2695"]
  }
}

locals {
  common_config = {
    ssh_pwauth = false
    users = [{
      name                = "lab"
      shell               = "/bin/bash"
      sudo                = "ALL=(ALL) NOPASSWD:ALL"
      lock_passwd         = true
      ssh_authorized_keys = [var.ssh_public_key]
    }]
  }

  auto_stop_files = [
    { path = "/etc/systemd/system/auto-stop.service", content = <<-EOT
      [Service]
      Type=oneshot
      ExecStart=/usr/bin/systemctl poweroff
    EOT
    },
    { path = "/etc/systemd/system/auto-stop.timer", content = <<-EOT
      [Timer]
      OnBootSec=${var.auto_stop_minutes}min
      [Install]
      WantedBy=timers.target
    EOT
    },
  ]
  auto_stop_command = ["systemctl", "enable", "--now", "auto-stop.timer"]

  wireguard_config = <<-EOT
    [Interface]
    Address = 10.99.0.1/30
    ListenPort = 51820
    PrivateKey = ${var.gateway_private_key}

    [Peer]
    # pfSense
    PublicKey = ${var.pfsense_public_key}
    AllowedIPs = 10.99.0.2/32, ${local.local_site}
  EOT

  # NAT applies to internet traffic only: the local site must see real source addresses.
  nftables_config = <<-EOT
    #!/usr/sbin/nft -f
    flush ruleset
    table ip pfa {
      chain forward {
        type filter hook forward priority filter; policy accept;
        tcp flags syn tcp option maxseg size set rt mtu
      }
      chain postrouting {
        type nat hook postrouting priority srcnat; policy accept;
        oifname != "wg0" ip saddr ${local.private_cidr} ip daddr != ${local.vpc_cidr} masquerade
      }
    }
  EOT
}

# The public address is attached before the server exists, so it has internet from its first second.
resource "aws_network_interface" "gateway" {
  subnet_id         = aws_subnet.public.id
  private_ips       = ["10.20.1.10"]
  security_groups   = [aws_security_group.gateway.id]
  source_dest_check = false # it forwards traffic for other machines
  tags              = { Name = "pfa-gateway" }
}

resource "aws_eip" "gateway" {
  domain            = "vpc"
  network_interface = aws_network_interface.gateway.id
  depends_on        = [aws_internet_gateway.site]
  tags              = { Name = "pfa-gateway" }
}

resource "aws_instance" "gateway" {
  ami                         = data.aws_ami.debian.id
  instance_type               = "t3.micro"
  user_data_replace_on_change = true
  # source_dest_check is set on aws_network_interface.gateway (line ~74); it
  # cannot also be set here when the instance attaches an explicit ENI.
  depends_on                  = [aws_eip.gateway, aws_route_table_association.public]
  tags                        = { Name = "pfa-gateway" }

  user_data = "#cloud-config\n${yamlencode(merge(local.common_config, {
    hostname       = "pfa-gateway"
    package_update = true
    packages       = ["wireguard", "nftables"]
    write_files = concat(local.auto_stop_files, [
      { path = "/etc/wireguard/wg0.conf", permissions = "0600", content = local.wireguard_config },
      { path = "/etc/nftables.conf", permissions = "0755", content = local.nftables_config },
      { path = "/etc/sysctl.d/90-forward.conf", content = "net.ipv4.ip_forward = 1\n" },
    ])
    runcmd = [
      local.auto_stop_command,
      ["sysctl", "--system"],
      ["systemctl", "enable", "nftables", "wg-quick@wg0"],
      ["systemctl", "restart", "nftables", "wg-quick@wg0"],
    ]
  }))}"

  primary_network_interface {
    network_interface_id = aws_network_interface.gateway.id
  }

  credit_specification {
    cpu_credits = "standard" # never bill for extra CPU
  }

  metadata_options {
    http_tokens = "required"
  }

  root_block_device {
    volume_type = "gp3"
    volume_size = 8
    encrypted   = true
  }
}

resource "aws_instance" "app" {
  ami                         = data.aws_ami.debian.id
  instance_type               = "t3.small"
  subnet_id                   = aws_subnet.private.id
  private_ip                  = "10.20.2.10"
  vpc_security_group_ids      = [aws_security_group.app.id]
  associate_public_ip_address = false
  user_data_replace_on_change = true
  depends_on                  = [aws_route_table_association.private]
  tags                        = { Name = "pfa-app" }

  user_data = "#cloud-config\n${yamlencode(merge(local.common_config, {
    hostname    = "pfa-app"
    write_files = local.auto_stop_files
    runcmd      = [local.auto_stop_command]
  }))}"

  credit_specification {
    cpu_credits = "standard"
  }

  metadata_options {
    http_tokens = "required"
  }

  root_block_device {
    volume_type = "gp3"
    volume_size = 12
    encrypted   = true
  }
}
