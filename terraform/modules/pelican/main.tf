terraform {
  required_providers {
    null = {
      source  = "hashicorp/null"
      version = "~> 3.0"
    }
  }
}

resource "null_resource" "pelican_install" {
  triggers = {
    server_id = var.server_id
  }

  connection {
    type        = "ssh"
    user        = "root"
    private_key = file(var.ssh_private_key_path)
    host        = var.server_ip
  }

  # Upload scripts
  provisioner "file" {
    source      = "${path.module}/scripts/install-panel.sh"
    destination = "/root/install-panel.sh"
  }

  provisioner "file" {
    source      = "${path.module}/scripts/install-wings.sh"
    destination = "/root/install-wings.sh"
  }
  
  provisioner "file" {
    source      = "${path.module}/cloud-init.yaml"
    destination = "/root/cloud-init.yaml"
  }

  provisioner "remote-exec" {
    inline = [
      "chmod +x /root/install-panel.sh /root/install-wings.sh",
      # Install dependencies first (simulating cloud-init)
      "apt-get update",
      "apt-get install -y curl wget git tar unzip software-properties-common apt-transport-https ca-certificates gnupg lsb-release",
      "curl -fsSL https://get.docker.com -o get-docker.sh",
      "sh get-docker.sh",
      "systemctl enable --now docker",
      
      # Install Panel
      "/root/install-panel.sh ${var.domain} ${var.admin_email} '${var.admin_password}'",
      
      # Install Wings & Cloudflared
      "/root/install-wings.sh ${var.domain} ${var.tunnel_token}"
    ]
  }
}
