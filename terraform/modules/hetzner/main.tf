terraform {
  required_providers {
    hcloud = {
      source  = "hetznercloud/hcloud"
      version = "~> 1.45"
    }
  }
}

resource "hcloud_ssh_key" "default" {
  name       = "pelican-ssh-key"
  public_key = file(var.ssh_public_key_path)
}

resource "hcloud_firewall" "pelican" {
  name = "pelican-firewall"

  # SSH - Emergency access
  dynamic "rule" {
    for_each = length(var.allowed_ssh_ips) > 0 ? [1] : []
    content {
      direction  = "in"
      protocol   = "tcp"
      port       = "22"
      source_ips = var.allowed_ssh_ips
    }
  }

  # HTTP/HTTPS - Only from Cloudflare
  rule {
    direction  = "in"
    protocol   = "tcp"
    port       = "80"
    source_ips = var.cloudflare_ipv4_ranges
  }

  rule {
    direction  = "in"
    protocol   = "tcp"
    port       = "443"
    source_ips = var.cloudflare_ipv4_ranges
  }

  # Game Server Ports (UDP/TCP) - Open to world
  # Example range: 25565 (Minecraft)
  rule {
    direction  = "in"
    protocol   = "tcp"
    port       = "25565"
    source_ips = ["0.0.0.0/0", "::/0"]
  }

  rule {
    direction  = "in"
    protocol   = "udp"
    port       = "25565"
    source_ips = ["0.0.0.0/0", "::/0"]
  }
  
  # Source Engine Ports
  rule {
    direction  = "in"
    protocol   = "tcp"
    port       = "27015"
    source_ips = ["0.0.0.0/0", "::/0"]
  }

  rule {
    direction  = "in"
    protocol   = "udp"
    port       = "27015"
    source_ips = ["0.0.0.0/0", "::/0"]
  }

  # Motor Town Server Ports
  rule {
    direction  = "in"
    protocol   = "udp"
    port       = "7777"
    source_ips = ["0.0.0.0/0", "::/0"]
  }

  rule {
    direction  = "in"
    protocol   = "tcp"
    port       = "9090"
    source_ips = ["0.0.0.0/0", "::/0"]
  }
}

resource "hcloud_server" "pelican" {
  name        = var.server_name
  server_type = var.server_type
  image       = var.image
  location    = var.location
  ssh_keys    = [hcloud_ssh_key.default.id]
  firewall_ids = [hcloud_firewall.pelican.id]
  
  public_net {
    ipv4_enabled = true
    ipv6_enabled = true
  }
}
