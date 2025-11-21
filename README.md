# Hetzner Pelican Server with Cloudflare Access

This project automates the deployment of a [Pelican Panel](https://pelican.dev) and Wings on a Hetzner Cloud server, secured by Cloudflare Access and Tunnel.

## Architecture

- **Hetzner Cloud**: Hosts the server (Ubuntu 24.04).
- **Cloudflare Tunnel**: Exposes the Panel, Wings API, and SSH securely without opening ports 80/443/22 to the public internet.
- **Cloudflare Access**: Protects the Panel, Wings API, and SSH with email-based authentication.
- **Cloudflare R2**: Stores the Terraform state (configured in `backend.tf`).
- **Direct Access**: Game server ports (UDP/TCP) are exposed directly to the internet via the Hetzner Firewall.

## Prerequisites

- **Hetzner Cloud Account**: API Token.
- **Cloudflare Account**: API Token, Account ID, Zone ID.
- **Cloudflare R2 Bucket**: Created manually for Terraform state storage.
- **Terraform / OpenTofu**: Installed locally (or use the Dev Container).
- **SSH Key**: A public/private key pair for server access.

## Development Environment

This project includes a **Dev Container** configuration. It is highly recommended to use it (via VS Code or GitHub Codespaces) as it comes pre-installed with:
- OpenTofu (Terraform fork)
- Node.js
- Git
- DNS Utilities (`dig`, `nslookup`)

## Setup & Deployment

1. **Clone the repository**:
   ```bash
   git clone <repository-url>
   cd hetzner-pelican-cloudflare
   ```

2. **Configure Variables**:
   Copy `terraform/terraform.tfvars.example` to `terraform/terraform.tfvars` and fill in your details.
   ```bash
   cp terraform/terraform.tfvars.example terraform/terraform.tfvars
   ```
   **Important**: Add your current IP address to `allowed_ssh_ips` in `terraform.tfvars` to allow the initial Terraform provisioner to connect via SSH.

3. **Initialize Terraform**:
   You need to provide the R2 credentials for the backend state.
   ```bash
   cd terraform
   export AWS_ACCESS_KEY_ID="<your-r2-access-key>"
   export AWS_SECRET_ACCESS_KEY="<your-r2-secret-key>"
   make init
   ```

4. **Deploy**:
   ```bash
   make apply
   ```

## Post-Deployment Steps

After Terraform completes successfully:

1. **Get Admin Credentials**:
   The admin password is generated automatically. Retrieve it with:
   ```bash
   make output
   # Or specifically:
   cd terraform && tofu output -raw admin_password
   ```

2. **Access the Panel**:
   - Go to `https://panel.yourdomain.com`.
   - Log in with the email defined in `admin_email` and the password retrieved above.

3. **Configure Wings (Node)**:
   - Log in to the Panel.
   - Go to **Admin** -> **Nodes** -> **Create New**.
   - **Name**: Main Node
   - **FQDN**: `wings.yourdomain.com`
   - **Scheme**: `HTTP` (Cloudflare Tunnel handles SSL termination)
   - **Port**: `8080`
   - **Daemon Port**: `8080`
   - **SFTP Port**: `2022`
   - Create the node.
   - Go to the **Configuration** tab and copy the YAML content.
   - SSH into the server:
     ```bash
     ssh root@<server-ip>
     ```
   - Paste the configuration into `/etc/pelican/config.yml`.
   - Start Wings:
     ```bash
     systemctl start wings
     ```

## Firewall & Ports

- **Management Ports**: Ports 80, 443, and 22 are **NOT** exposed directly. They are accessed via Cloudflare Tunnel.
- **Game Ports**: Game server ports are opened in the Hetzner Firewall.
  - Default: `25565` (Minecraft), `27015` (Source Engine).
  - Motor Town: `7777` (UDP), `9090` (TCP).
- To add more ports, edit `terraform/modules/hetzner/main.tf` and run `make apply`.

## Troubleshooting

- **DNS/Connection Issues**:
  - Ensure your IP (IPv4/IPv6) is allowed in the Cloudflare Access policies if you are bypassing authentication for Wings/Panel communication.
  - Check Cloudflare Tunnel logs: `ssh root@<ip> "journalctl -u cloudflared"`
- **Wings Not Starting**:
  - Check logs: `ssh root@<ip> "journalctl -u wings"`
  - Ensure `config.yml` is correct.
- **Panel Errors**:
  - Check logs: `/var/www/pelican/storage/logs/`

## Maintenance

- **Update Infrastructure**:
  Modify Terraform files and run:
  ```bash
  make apply
  ```
- **SSH Access**:
  You can SSH directly using the server IP (if your IP is in `allowed_ssh_ips`) or via the Cloudflare Tunnel hostname `ssh.yourdomain.com` (requires `cloudflared access ssh` configuration on client).
