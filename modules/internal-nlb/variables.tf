variable "name" {
  description = "Prefixo dos nomes dos recursos do ambiente."
  type        = string
}

variable "vpc_id" {
  description = "VPC compartilhada."
  type        = string
}

variable "subnet_ids" {
  description = "Subnets privadas em que o NLB interno e criado."
  type        = list(string)

  validation {
    condition     = length(var.subnet_ids) >= 2
    error_message = "Informe ao menos duas subnets, em zonas de disponibilidade diferentes."
  }
}

variable "listener_port" {
  description = "Porta TCP do listener, usada pelo VPC Link do API Gateway."
  type        = number
  default     = 80
}

variable "target_port" {
  description = "Porta dos pods da aplicacao registrados no target group."
  type        = number
  default     = 8000
}

variable "health_check_path" {
  description = "Rota HTTP de saude da aplicacao."
  type        = string
  default     = "/up"
}

variable "allowed_source_security_group_ids" {
  description = "Security Groups autorizados a chamar o listener, como o do VPC Link."
  type        = map(string)
}

variable "target_security_group_id" {
  description = "Security Group dos nos e pods do EKS, que passa a aceitar trafego do NLB na porta da aplicacao."
  type        = string
}
