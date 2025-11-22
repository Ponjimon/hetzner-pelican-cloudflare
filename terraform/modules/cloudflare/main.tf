terraform {
  required_providers {
    cloudflare = {
      source  = "cloudflare/cloudflare"
      version = "~> 5"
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
  account_id    = var.cloudflare_account_id
  name          = "pelican-tunnel"
  tunnel_secret = base64sha256(random_password.tunnel_secret.result)
  config_src    = "cloudflare"
}

resource "cloudflare_zero_trust_tunnel_cloudflared_config" "pelican" {
  account_id = var.cloudflare_account_id
  tunnel_id  = cloudflare_zero_trust_tunnel_cloudflared.pelican.id

  config = {
    ingress = [
      {
        hostname = "panel.${var.domain}"
        service  = "http://localhost:80"
      },
      {
        hostname = "wings.${var.domain}"
        service  = "http://localhost:8080"
      },
      {
        hostname = "ssh.${var.domain}"
        service  = "ssh://localhost:22"
      },
      {
        service = "http_status:404"
      }
    ]
  }
}

resource "terraform_data" "worker_build" {
  triggers_replace = [
    sha256(join("", [for f in fileset("${path.module}/../../../worker/src", "**") : file("${path.module}/../../../worker/src/${f}")])),
    file("${path.module}/../../../worker/package.json")
  ]

  provisioner "local-exec" {
    command = "cd ${path.module}/../../../worker && bun install && bun build src/index.ts --outfile dist/worker.js --minify"
  }
}

data "local_file" "worker_script" {
  filename   = "${path.module}/../../../worker/dist/worker.js"
  depends_on = [terraform_data.worker_build]
}

resource "cloudflare_worker" "firewall_updater" {
  account_id = var.cloudflare_account_id
  name       = "pelican-firewall-updater"
}

resource "cloudflare_worker_version" "firewall_updater" {
  account_id         = var.cloudflare_account_id
  worker_id          = cloudflare_worker.firewall_updater.id
  main_module        = "worker.js"
  compatibility_date = "2024-11-22"

  modules = [{
    name         = "worker.js"
    content_file = data.local_file.worker_script.filename
    content_type = "application/javascript+module"
  }]

  bindings = [
    {
      name = "HETZNER_API_TOKEN"
      type = "secret_text"
      text = var.hetzner_api_token
    },
    {
      name = "WEBHOOK_SECRET"
      type = "secret_text"
      text = var.webhook_secret
    },
    {
      name = "HETZNER_FIREWALL_ID"
      type = "plain_text"
      text = var.hetzner_firewall_id
    }
  ]
}

resource "cloudflare_workers_deployment" "firewall_updater" {
  account_id  = var.cloudflare_account_id
  script_name = cloudflare_worker.firewall_updater.name
  strategy    = "percentage"
  versions = [{
    percentage = 100
    version_id = cloudflare_worker_version.firewall_updater.id
  }]
}

resource "cloudflare_workers_custom_domain" "firewall_updater" {
  account_id  = var.cloudflare_account_id
  zone_id     = var.cloudflare_zone_id
  hostname    = "webhook.${var.domain}"
  service     = cloudflare_worker.firewall_updater.name
  environment = "production"
  depends_on  = [cloudflare_workers_deployment.firewall_updater]
}

# DNS Records
resource "cloudflare_dns_record" "panel" {
  zone_id = var.cloudflare_zone_id
  name    = "panel.${var.domain}"
  content = "${cloudflare_zero_trust_tunnel_cloudflared.pelican.id}.cfargotunnel.com"
  type    = "CNAME"
  proxied = true
  ttl     = 1
}

resource "cloudflare_dns_record" "wings" {
  zone_id = var.cloudflare_zone_id
  name    = "wings.${var.domain}"
  content = "${cloudflare_zero_trust_tunnel_cloudflared.pelican.id}.cfargotunnel.com"
  type    = "CNAME"
  proxied = true
  ttl     = 1
}

resource "cloudflare_dns_record" "ssh" {
  zone_id = var.cloudflare_zone_id
  name    = "ssh.${var.domain}"
  content = "${cloudflare_zero_trust_tunnel_cloudflared.pelican.id}.cfargotunnel.com"
  type    = "CNAME"
  proxied = true
  ttl     = 1
}

# Direct A record for game servers (Bypassing Cloudflare Proxy)
resource "cloudflare_dns_record" "game" {
  zone_id = var.cloudflare_zone_id
  name    = "game.${var.domain}"
  content = var.server_ip
  type    = "A"
  proxied = false
  ttl     = 1
}

# Access Application - Panel
resource "cloudflare_zero_trust_access_application" "panel" {
  account_id       = var.cloudflare_account_id
  name             = "Pelican Panel"
  domain           = "panel.${var.domain}"
  type             = "self_hosted"
  session_duration = "24h"

  policies = [
    {
      id         = cloudflare_zero_trust_access_policy.panel_admin.id
      precedence = 1
    },
    {
      id         = cloudflare_zero_trust_access_policy.bypass_server_ip.id
      precedence = 2
    }
  ]
}

resource "cloudflare_zero_trust_access_policy" "panel_admin" {
  account_id = var.cloudflare_account_id
  name       = "Admin Access"
  decision   = "allow"

  include = [{
    email_domain = { domain = "ify.re" }
  }]
}

resource "cloudflare_zero_trust_access_policy" "bypass_server_ip" {
  account_id = var.cloudflare_account_id
  name       = "Bypass Server IP"
  decision   = "bypass"

  include = [
    { ip = { ip = var.server_ip } },
    { ip = { ip = var.server_ipv6 } }
  ]
}

# Access Application - Wings
resource "cloudflare_zero_trust_access_application" "wings" {
  account_id       = var.cloudflare_account_id
  name             = "Pelican Wings"
  domain           = "wings.${var.domain}"
  type             = "self_hosted"
  session_duration = "24h"

  policies = [
    {
      id         = cloudflare_zero_trust_access_policy.wings_admin.id
      precedence = 1
    },
    {
      id         = cloudflare_zero_trust_access_policy.bypass_server_ip.id
      precedence = 2
    }
  ]
}

resource "cloudflare_zero_trust_access_policy" "wings_admin" {
  account_id = var.cloudflare_account_id
  name       = "Admin Access"
  decision   = "allow"

  include = [{
    email_domain = { domain = "ify.re" }
  }]
}

# Access Application - SSH
resource "cloudflare_zero_trust_access_application" "ssh" {
  account_id       = var.cloudflare_account_id
  name             = "SSH Access"
  domain           = "ssh.${var.domain}"
  type             = "ssh"
  session_duration = "24h"

  policies = [
    {
      id         = cloudflare_zero_trust_access_policy.ssh_admin.id
      precedence = 1
    }
  ]
}

resource "cloudflare_zero_trust_access_policy" "ssh_admin" {
  account_id = var.cloudflare_account_id
  name       = "Admin Access"
  decision   = "allow"

  include = [{
    email_domain = { domain = "ify.re" }
  }]
}
