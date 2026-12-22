variable "name" {
  description = "Prefixo dos nomes dos recursos do ambiente."
  type        = string
}

variable "environment" {
  description = "Ambiente atendido pelo HTTP API."
  type        = string

  validation {
    condition     = contains(["homolog", "production"], var.environment)
    error_message = "Use homolog ou production."
  }
}

variable "vpc_id" {
  description = "VPC compartilhada."
  type        = string
}

variable "subnet_ids" {
  description = "Subnets privadas das interfaces do VPC Link."
  type        = list(string)
}

variable "nlb_listener_arn" {
  description = "Listener do NLB interno da aplicacao."
  type        = string
}

variable "nlb_security_group_id" {
  description = "Security Group do NLB, unico destino do VPC Link."
  type        = string
}

variable "nlb_listener_port" {
  description = "Porta do listener do NLB."
  type        = number
  default     = 80
}

variable "customer_jwt_authorizer_enabled" {
  description = "Cria o JWT Authorizer e a rota do cliente. A AWS exige que <issuer>/.well-known/openid-configuration responda na criacao do authorizer, e esse documento e publicado pela Function de autenticacao no proprio HTTP API."
  type        = bool
  default     = false
}

variable "jwt_audience" {
  description = "Audiencia exigida no JWT do cliente, igual a emitida pela Function e validada pela aplicacao."
  type        = string
  default     = "tech-challenge-oficina-api"
}

variable "throttling_burst_limit" {
  description = "Rajada maxima de requisicoes no stage."
  type        = number
  default     = 100
}

variable "throttling_rate_limit" {
  description = "Requisicoes por segundo sustentadas no stage."
  type        = number
  default     = 50
}

variable "authentication_throttling_burst_limit" {
  description = "Rajada maxima nas rotas de autenticacao."
  type        = number
  default     = 10
}

variable "authentication_throttling_rate_limit" {
  description = "Requisicoes por segundo sustentadas nas rotas de autenticacao."
  type        = number
  default     = 5
}

variable "access_log_retention_days" {
  description = "Retencao dos access logs no CloudWatch Logs."
  type        = number
  default     = 7
}
