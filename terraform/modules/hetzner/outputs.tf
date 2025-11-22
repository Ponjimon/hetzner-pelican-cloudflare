output "server_ip" {
  value = hcloud_server.pelican.ipv4_address
}

output "server_id" {
  value = hcloud_server.pelican.id
}

output "server_ipv6" {
  value = hcloud_server.pelican.ipv6_address
}

output "firewall_id" {
  value = hcloud_firewall.pelican.id
}
