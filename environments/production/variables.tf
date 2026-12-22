variable "aws_region" {
  description = "Regiao AWS do stack."
  type        = string
  default     = "us-east-2"
}

variable "state_bucket" {
  description = "Bucket do state remoto, usado para ler as saidas do stack compartilhado."
  type        = string
}

variable "jwt_audience" {
  description = "Audiencia do JWT do cliente no ambiente."
  type        = string
  default     = "tech-challenge-oficina-api"
}

variable "customer_jwt_authorizer_enabled" {
  description = "Liga o JWT Authorizer e a rota /api/client/{proxy+}; exige a descoberta OpenID publicada pela Function no HTTP API do ambiente."
  type        = bool
  default     = false
}
