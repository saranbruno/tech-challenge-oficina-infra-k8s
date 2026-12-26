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

variable "github_owner_id" {
  description = "Identificador numerico do dono dos repositorios, usado no subject imutavel do token OIDC do GitHub."
  type        = number
  default     = 227184009
}

variable "repositories" {
  description = "Repositorios que recebem roles OIDC, com nome e identificador numerico, indexados pelo prefixo das chaves de state."
  type = map(object({
    name = string
    id   = number
  }))
  default = {
    "infra-k8s"   = { name = "tech-challenge-oficina-infra-k8s", id = 1497091170 }
    "infra-db"    = { name = "tech-challenge-oficina-infra-db", id = 1497091295 }
    "lambda-auth" = { name = "tech-challenge-oficina-lambda-auth", id = 1497091062 }
  }
}

variable "application_repository" {
  description = "Repositorio da aplicacao, que recebe roles OIDC de entrega continua com privilegio minimo."
  type = object({
    name = string
    id   = number
  })
  default = { name = "Tech-Challenge-Oficina", id = 1299803977 }
}

variable "application_ecr_repository_name" {
  description = "Repositorio ECR da imagem da aplicacao."
  type        = string
  default     = "tech-challenge-oficina"
}

variable "cluster_name" {
  description = "Cluster EKS em que a aplicacao e implantada."
  type        = string
  default     = "tc-oficina"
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
