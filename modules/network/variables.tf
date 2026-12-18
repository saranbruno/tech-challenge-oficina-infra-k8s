variable "name" {
  description = "Prefixo dos nomes dos recursos de rede."
  type        = string
}

variable "cluster_name" {
  description = "Nome do cluster EKS, usado nas tags de descoberta das subnets."
  type        = string
}

variable "cidr_block" {
  description = "Bloco CIDR da VPC."
  type        = string
  default     = "10.40.0.0/16"

  validation {
    condition     = can(cidrnetmask(var.cidr_block))
    error_message = "Informe um bloco CIDR IPv4 valido."
  }
}

variable "az_count" {
  description = "Quantidade de zonas de disponibilidade usadas."
  type        = number
  default     = 2

  validation {
    condition     = var.az_count >= 2 && var.az_count <= 4
    error_message = "Use entre 2 e 4 zonas de disponibilidade."
  }
}

variable "aws_region" {
  description = "Regiao AWS, usada no nome do servico do VPC Endpoint."
  type        = string
}
