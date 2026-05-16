variable "domain_name" {
  description = "Root domain name"
  type        = string
  default     = "nexacode.store"
}

variable "subdomain" {
  description = "Target subdomain (e.g. 'cv' → cv.nexacode.store)"
  type        = string
  default     = "cv"
}

variable "region" {
  description = "Main AWS region"
  type        = string
  default     = "us-east-1"
}