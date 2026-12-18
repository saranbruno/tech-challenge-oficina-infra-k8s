variable "aws_region" {
  description = "Regiao AWS do stack."
  type        = string
  default     = "us-east-2"
}

variable "name" {
  description = "Prefixo dos recursos compartilhados e nome do cluster."
  type        = string
  default     = "tc-oficina"
}

variable "kubernetes_version" {
  description = "Versao do Kubernetes do EKS: a versao padrao do EKS em 2026-12-17."
  type        = string
  default     = "1.37"
}

variable "environments" {
  description = "Ambientes isolados por namespace no cluster compartilhado."
  type        = set(string)
  default     = ["homolog", "production"]
}

variable "ecr_repository_name" {
  description = "Repositorio ECR da imagem da aplicacao."
  type        = string
  default     = "tech-challenge-oficina"
}

variable "cluster_admin_role_names" {
  description = "Roles IAM de pessoas com acesso administrativo ao cluster, informadas pela variavel CLUSTER_ADMIN_ROLE_NAMES do GitHub."
  type        = list(string)
  default     = []
}
