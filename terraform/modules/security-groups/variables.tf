variable "vpc_id" {
  description = "VPC ID"
  type        = string
}

variable "environment" {
  description = "Deployment environment"
  type        = string
}

variable "allowed_cidr_blocks" {
  description = "CIDR blocks allowed inbound access"
  type        = list(string)
  default     = []
}
