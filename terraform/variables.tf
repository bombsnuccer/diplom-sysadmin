variable "cloud_id" {
  type        = string
  description = "Yandex Cloud ID"
}

variable "folder_id" {
  type        = string
  description = "Yandex Cloud Folder ID"
}

variable "sa_key_file" {
  type        = string
  default     = "~/.yc-keys/key.json"
  description = "Path to Service Account key JSON outside git repo"
}

variable "ssh_public_key_path" {
  type        = string
  default     = "~/.ssh/id_ed25519.pub"
  description = "Path to SSH public key"
}

variable "preemptible" {
  type        = bool
  default     = true
  description = "Use preemptible VMs during dev; set false before final defense"
}
