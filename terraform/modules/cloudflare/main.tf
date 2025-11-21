terraform {
  required_providers {
    cloudflare = {
      source  = "cloudflare/cloudflare"
      version = "~> 4.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.0"
    }
  }
}

resource "random_password" "tunnel_secret" {
  length  = 32
  special = true
}

resource "cloudflare_zero_trust_tunnel_cloudflared" "pelican" {
  account_id = var.cloudflare_account_id
  name       = "pelican-tunnel"
  secret     = base64sha256(random_password.tunnel_secret.result)
  config_src = "cloudflare"
}

resource "cloudflare_zero_trust_tunnel_cloudflared_config" "pelican" {
  account_id = var.cloudflare_account_id
  tunnel_id  = cloudflare_zero_trust_tunnel_cloudflared.pelican.id

  config {
    ingress_rule {
      hostname = "panel.${var.domain}"
      service  = "http://localhost:80"
    }
    
    ingress_rule {
      hostname = "wings.${var.domain}"
      service  = "http://localhost:8080"
    }

    ingress_rule {
      hostname = "ssh.${var.domain}"
      service  = "ssh://localhost:22"
    }

    ingress_rule {
      service = "http_status:404"
    }
  }
}

# DNS Records
resource "cloudflare_record" "panel" {
  zone_id = var.cloudflare_zone_id
  name    = "panel.${var.domain}"
  content = "${cloudflare_zero_trust_tunnel_cloudflared.pelican.id}.cfargotunnel.com"
  type    = "CNAME"
  proxied = true
}

resource "cloudflare_record" "wings" {
  zone_id = var.cloudflare_zone_id
  name    = "wings.${var.domain}"
  content = "${cloudflare_zero_trust_tunnel_cloudflared.pelican.id}.cfargotunnel.com"
  type    = "CNAME"
  proxied = true
}

resource "cloudflare_record" "ssh" {
  zone_id = var.cloudflare_zone_id
  name    = "ssh.${var.domain}"
  content = "${cloudflare_zero_trust_tunnel_cloudflared.pelican.id}.cfargotunnel.com"
  type    = "CNAME"
  proxied = true
}

# Direct A record for game servers (Bypassing Cloudflare Proxy)
resource "cloudflare_record" "game" {
  zone_id = var.cloudflare_zone_id
  name    = "game.${var.domain}"
  content = var.server_ip
  type    = "A"
  proxied = false
}

# Access Application - Panel
resource "cloudflare_zero_trust_access_application" "panel" {
  account_id          = var.cloudflare_account_id
  name                = "Pelican Panel"
  domain              = "panel.${var.domain}"
  type                = "self_hosted"
  session_duration    = "24h"
  
  policies = [
    cloudflare_zero_trust_access_policy.panel_admin.id,
    cloudflare_zero_trust_access_policy.bypass_server_ip.id
  ]
}

resource "cloudflare_zero_trust_access_policy" "panel_admin" {
  account_id = var.cloudflare_account_id
  name       = "Admin Access"
  decision   = "allow"

  include {
    email_domain = ["ify.re"]
  }
}

resource "cloudflare_zero_trust_access_policy" "bypass_server_ip" {
  account_id = var.cloudflare_account_id
  name       = "Bypass Server IP"
  decision   = "bypass"

  include {
    ip = [var.server_ip, var.server_ipv6]
  }
}

# Access Application - Wings
resource "cloudflare_zero_trust_access_application" "wings" {
  account_id          = var.cloudflare_account_id
  name                = "Pelican Wings"
  domain              = "wings.${var.domain}"
  type                = "self_hosted"
  session_duration    = "24h"

  policies = [
    cloudflare_zero_trust_access_policy.wings_admin.id,
    cloudflare_zero_trust_access_policy.bypass_server_ip.id
  ]
}

resource "cloudflare_zero_trust_access_policy" "wings_admin" {
  account_id = var.cloudflare_account_id
  name       = "Admin Access"
  decision   = "allow"

  include {
    email_domain = ["ify.re"]
  }
}

# Access Application - SSH
resource "cloudflare_zero_trust_access_application" "ssh" {
  account_id          = var.cloudflare_account_id
  name                = "SSH Access"
  domain              = "ssh.${var.domain}"
  type                = "ssh"
  session_duration    = "24h"

  policies = [
    cloudflare_zero_trust_access_policy.ssh_admin.id
  ]
}

resource "cloudflare_zero_trust_access_policy" "ssh_admin" {
  account_id = var.cloudflare_account_id
  name       = "Admin Access"
  decision   = "allow"

  include {
    email_domain = ["ify.re"]
  }
}
