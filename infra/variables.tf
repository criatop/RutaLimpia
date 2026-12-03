variable "region" {
  type    = string
  default = "us-east-1"
}

variable "project_name" {
  type    = string
  default = "rutalimpia"
}

variable "instance_type" {
  type    = string
  default = "t3.medium"
}

variable "manager_count" {
  type    = number
  default = 1
}

variable "worker_count" {
  type    = number
  default = 2
}

variable "key_name" {
  type    = string
  default = "rutalimpia-key"
}

variable "lambda_role_name" {
  type    = string
  default = "LabRole"
}

variable "swarm_advertise_addr" {
  type    = string
  default = ""
}
