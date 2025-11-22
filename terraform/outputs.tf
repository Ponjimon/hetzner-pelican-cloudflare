output "server_ip" {
  value = module.hetzner.server_ip
}

output "panel_url" {
  value = "https://panel.${var.domain}"
}

output "wings_url" {
  value = "https://wings.${var.domain}"
}

output "ssh_command" {
  value = "ssh root@${module.hetzner.server_ip}"
}

output "tunnel_name" {
  value = module.cloudflare.tunnel_name
}

output "admin_password" {
  value     = random_password.admin_password.result
  sensitive = true
}

output "webhook_url" {
  value = "https://webhook.${var.domain}"
}

output "webhook_secret" {
  value     = random_password.webhook_secret.result
  sensitive = true
}

output "next_steps" {
  value = <<EOT
  
  Installation Complete!
  
  1. Access the Panel at https://panel.${var.domain}
  2. Complete the installation wizard if prompted, or log in.
  3. Create a new Node in the Panel:
     - Name: Main Node
     - FQDN: wings.${var.domain}
     - Scheme: HTTP (Cloudflare Tunnel handles SSL)
     - Port: 8080
  4. Click on the "Configuration" tab for the new node and copy the Configuration YAML.
  5. SSH into your server: ssh root@${module.hetzner.server_ip}
  6. Paste the configuration into /etc/pelican/config.yml
  7. Start Wings: systemctl start wings

  8. Configure Webhook in Pelican:
     - Go to Admin -> Settings -> Webhooks (if available) or configure it via API/Plugin.
     - URL: https://webhook.${var.domain}
     - Header: X-Authorization
     - Secret: (Run 'tofu output -raw webhook_secret' to see it)
     - Events: created: Allocation, updated: Allocation, deleted: Allocation
  
  Note: Since we are using Cloudflare Tunnel, Wings should be configured to listen on port 8080 locally, 
  and Cloudflare will proxy traffic to it. Ensure "Behind Proxy" is selected if available, 
  or just rely on the tunnel.
  
  EOT
}
