variable "cluster_name" {
  description = "Name of the EKS cluster"
  type        = string
}

variable "enable_ebs_csi_driver" {
  description = "Enable EBS CSI driver IAM role"
  type        = bool
  default     = true
}

variable "tags" {
  description = "Tags to apply to resources"
  type        = map(string)
  default     = {}
}
