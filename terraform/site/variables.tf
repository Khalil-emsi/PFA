variable "aws_profile" {
  description = "Local AWS CLI profile, refreshed with `aws login`"
  type        = string
  default     = "aws-toolkit"
}

variable "ssh_public_key" {
  description = "Public part of the lab SSH key"
  type        = string
}

variable "gateway_private_key" {
  description = "WireGuard private key of the cloud gateway"
  type        = string
  sensitive   = true
}

variable "pfsense_public_key" {
  description = "WireGuard public key of pfSense"
  type        = string
}

variable "auto_stop_minutes" {
  description = "Servers switch themselves off after this time, in case they are forgotten"
  type        = number
  default     = 480
}
