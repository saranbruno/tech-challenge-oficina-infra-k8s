variable "aws_region" {
  description = "Regiao AWS de todos os recursos do projeto."
  type        = string
  default     = "us-east-2"
}

variable "state_bucket_name" {
  description = "Nome do bucket S3 do state remoto, criado antes do primeiro init e importado por este stack."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9][a-z0-9.-]{1,61}[a-z0-9]$", var.state_bucket_name))
    error_message = "O nome do bucket deve seguir as regras de nomenclatura do S3."
  }
}

variable "github_owner" {
  description = "Usuario ou organizacao dona dos repositorios no GitHub."
  type        = string
  default     = "saranbruno"
}

variable "repositories" {
  description = "Repositorios que recebem roles OIDC, indexados pelo prefixo das chaves de state."
  type = map(object({
    name = string
  }))
  default = {
    "infra-k8s" = { name = "tech-challenge-oficina-infra-k8s" }
    "infra-db"  = { name = "tech-challenge-oficina-infra-db" }
  }
}

variable "budget_limit_usd" {
  description = "Limite mensal do AWS Budget em dolares."
  type        = number
  default     = 50

  validation {
    condition     = var.budget_limit_usd > 0
    error_message = "O limite do orcamento deve ser positivo."
  }
}

variable "budget_alert_emails" {
  description = "Destinatarios dos alertas do AWS Budget, informados somente em arquivo local nao versionado. Sem destinatarios, o budget e criado sem alertas."
  type        = list(string)
  default     = []

  validation {
    condition     = alltrue([for email in var.budget_alert_emails : can(regex("^[^@\\s]+@[^@\\s]+\\.[^@\\s]+$", email))])
    error_message = "Todos os destinatarios devem ser e-mails validos."
  }
}
