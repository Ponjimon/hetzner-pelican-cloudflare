module "hetzner" {
  source              = "./modules/hetzner"
  hcloud_token        = var.hcloud_token
  server_type         = var.server_type
  location            = var.server_location
  ssh_public_key_path = var.ssh_public_key_path
  allowed_ssh_ips     = var.allowed_ssh_ips
}

resource "random_password" "admin_password" {
  length  = 16
  special = true
  upper   = true
  lower   = true
  numeric = true
}

resource "random_password" "webhook_secret" {
  length  = 32
  special = false
}

module "cloudflare" {
  source                = "./modules/cloudflare"
  cloudflare_account_id = var.cloudflare_account_id
  cloudflare_zone_id    = var.cloudflare_zone_id
  domain                = var.domain
  server_ip             = module.hetzner.server_ip
  server_ipv6           = module.hetzner.server_ipv6
  admin_email           = var.admin_email
  hetzner_api_token     = var.hcloud_token
  hetzner_firewall_id   = module.hetzner.firewall_id
  webhook_secret        = random_password.webhook_secret.result
}

module "pelican" {
  source               = "./modules/pelican"
  server_ip            = module.hetzner.server_ip
  server_id            = module.hetzner.server_id
  domain               = var.domain
  admin_email          = var.admin_email
  admin_password       = random_password.admin_password.result
  tunnel_token         = module.cloudflare.tunnel_token
  ssh_private_key_path = replace(var.ssh_public_key_path, ".pub", "")

  depends_on = [module.hetzner, module.cloudflare]
}
