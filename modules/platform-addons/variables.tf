variable "cluster_name" {
  description = "Nome do cluster EKS."
  type        = string
}

variable "aws_region" {
  description = "Regiao AWS do cluster."
  type        = string
}

variable "vpc_id" {
  description = "VPC do cluster, informada ao AWS Load Balancer Controller."
  type        = string
}

variable "oidc_provider_arn" {
  description = "ARN do provedor OIDC do cluster, usado no trust das roles IRSA."
  type        = string
}

variable "oidc_issuer_url" {
  description = "URL do emissor OIDC do cluster."
  type        = string
}

variable "secrets_prefix" {
  description = "Prefixo dos segredos do Secrets Manager lidos pelo External Secrets Operator."
  type        = string
}

variable "chart_versions" {
  description = "Versoes dos charts Helm dos addons."
  type        = map(string)
  default = {
    "cluster-autoscaler"           = "9.61.0"
    "aws-load-balancer-controller" = "3.8.0"
    "external-secrets"             = "2.15.0"
  }
}

variable "scale_down_unneeded_time" {
  description = "Tempo que um no ocioso aguarda antes de ser removido pelo Cluster Autoscaler."
  type        = string
  default     = "5m"
}
