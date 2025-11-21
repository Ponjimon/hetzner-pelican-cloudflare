output "tunnel_token" {
  value = base64encode(jsonencode({
    a = var.cloudflare_account_id
    t = cloudflare_zero_trust_tunnel_cloudflared.pelican.id
    s = base64sha256(random_password.tunnel_secret.result)
  }))
  sensitive = true
}

output "tunnel_id" {
  value = cloudflare_zero_trust_tunnel_cloudflared.pelican.id
}

output "tunnel_name" {
  value = cloudflare_zero_trust_tunnel_cloudflared.pelican.name
}

output "tunnel_secret" {
  value     = base64sha256(random_password.tunnel_secret.result)
  sensitive = true
}
