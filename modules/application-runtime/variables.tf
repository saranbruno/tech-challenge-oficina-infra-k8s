variable "name" {
  description = "Prefixo dos recursos do ambiente."
  type        = string
}

variable "environment" {
  description = "Ambiente, igual ao namespace e ao schema."
  type        = string
}

variable "secrets_prefix" {
  description = "Prefixo dos segredos do projeto no Secrets Manager."
  type        = string
  default     = "tc-oficina"
}

variable "cluster_name" {
  description = "Cluster EKS compartilhado."
  type        = string
}

variable "oidc_provider_arn" {
  description = "Provider OIDC do cluster para IRSA."
  type        = string
}

variable "oidc_issuer_url" {
  description = "URL do emissor OIDC do cluster."
  type        = string
}

variable "service_account_name" {
  description = "ServiceAccount da aplicacao no namespace do ambiente."
  type        = string
  default     = "oficina-api"
}

variable "delivery_role_name" {
  description = "Role OIDC de entrega continua da aplicacao no ambiente, criada pelo bootstrap."
  type        = string
}

variable "deployer_group" {
  description = "Grupo Kubernetes ligado ao ClusterRole de entrega no namespace do ambiente."
  type        = string
}

variable "secret_version" {
  description = "Versao dos valores gerados do segredo da aplicacao; incremente para rotacionar."
  type        = number
  default     = 1
}
