variable "cloudflare_account_id" {
  type = string
}

variable "cloudflare_zone_id" {
  type = string
}

variable "domain" {
  type = string
}

variable "server_ip" {
  type = string
}

variable "server_ipv6" {
  type = string
}

variable "admin_email" {
  type = string
}

variable "hetzner_api_token" {
  type      = string
  sensitive = true
}

variable "hetzner_firewall_id" {
  type = string
}

variable "webhook_secret" {
  type      = string
  sensitive = true
}
