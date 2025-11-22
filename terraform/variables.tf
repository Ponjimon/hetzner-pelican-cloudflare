variable "hcloud_token" {
  description = "Hetzner Cloud API Token"
  type        = string
  sensitive   = true
}

variable "cloudflare_api_token" {
  description = "Cloudflare API Token"
  type        = string
  sensitive   = true
}

variable "cloudflare_account_id" {
  description = "Cloudflare Account ID"
  type        = string
}

variable "cloudflare_zone_id" {
  description = "Cloudflare Zone ID"
  type        = string
}

variable "domain" {
  description = "Base domain for the Pelican installation (e.g., example.com)"
  type        = string
}

variable "admin_email" {
  description = "Email address for the initial admin user and Cloudflare Access"
  type        = string
}

variable "server_location" {
  description = "Hetzner server location"
  type        = string
  default     = "nbg1"
}

variable "server_type" {
  description = "Hetzner server type"
  type        = string
  default     = "cx23"
}

variable "ssh_public_key_path" {
  description = "Path to the public SSH key to upload to Hetzner"
  type        = string
  default     = "~/.ssh/id_rsa.pub"
}

variable "allowed_ssh_ips" {
  description = "List of IP addresses allowed to SSH directly (emergency access)"
  type        = list(string)
  default     = []
}

variable "s3_access_key" {
  description = "S3 Access Key for Backend"
  type        = string
  sensitive   = true
}

variable "s3_secret_key" {
  description = "S3 Secret Key for Backend"
  type        = string
  sensitive   = true
}

variable "s3_endpoint" {
  description = "S3 Endpoint for Backend"
  type        = string
}
