variable "project_name" {
  description = "Project name used for resource naming"
  type        = string
  default     = "multi-region-dr"
}

variable "environment" {
  type    = string
  default = "prod"
}

variable "primary_region" {
  description = "Primary AWS region"
  type        = string
  default     = "us-east-1"
}

variable "secondary_region" {
  description = "Secondary (DR) AWS region"
  type        = string
  default     = "eu-west-1"
}

variable "primary_vpc_cidr" {
  type    = string
  default = "10.0.0.0/16"
}

variable "secondary_vpc_cidr" {
  type    = string
  default = "10.1.0.0/16"
}

variable "db_name" {
  type    = string
  default = "appdb"
}

variable "db_username" {
  type      = string
  default   = "dbadmin"
  sensitive = true
}

variable "instance_type" {
  description = "EC2 instance type for app servers"
  type        = string
  default     = "t3.micro"
}

variable "primary_asg_min" {
  type    = number
  default = 2
}

variable "primary_asg_max" {
  type    = number
  default = 6
}

variable "secondary_asg_min" {
  description = "Warm standby — minimal instances, scale up on failover"
  type        = number
  default     = 1
}

variable "secondary_asg_max" {
  type    = number
  default = 6
}

variable "domain_name" {
  description = "Route 53 hosted zone domain"
  type        = string
  default     = "example.com"
}

variable "app_subdomain" {
  type    = string
  default = "app"
}
