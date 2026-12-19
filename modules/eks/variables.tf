variable "name" {
  description = "Nome do cluster EKS."
  type        = string
}

variable "kubernetes_version" {
  description = "Versao do Kubernetes do plano de controle."
  type        = string
}

variable "control_plane_subnet_ids" {
  description = "Subnets das interfaces do plano de controle."
  type        = list(string)
}

variable "node_subnet_ids" {
  description = "Subnets dos nos do managed node group."
  type        = list(string)
}

variable "public_access_cidrs" {
  description = "Blocos CIDR autorizados no endpoint publico da API do Kubernetes."
  type        = list(string)
  default     = ["0.0.0.0/0"]
}

variable "node_instance_type" {
  description = "Tipo de instancia dos nos."
  type        = string
  default     = "c7i-flex.large"
}

variable "node_min_size" {
  description = "Quantidade minima de nos."
  type        = number
  default     = 1
}

variable "node_max_size" {
  description = "Quantidade maxima de nos."
  type        = number
  default     = 3
}

variable "node_desired_size" {
  description = "Quantidade inicial de nos; depois da criacao, o Cluster Autoscaler controla o valor."
  type        = number
  default     = 1
}

variable "node_disk_size" {
  description = "Tamanho em GiB do volume raiz dos nos."
  type        = number
  default     = 20
}

variable "node_max_pods" {
  description = "Maximo de pods por no, viabilizado pela prefix delegation do VPC CNI."
  type        = number
  default     = 110
}

variable "addon_versions" {
  description = "Versoes dos addons gerenciados do EKS."
  type        = map(string)
  default = {
    "vpc-cni"        = "v1.23.4-eksbuild.1"
    "kube-proxy"     = "v1.37.0-eksbuild.48"
    "coredns"        = "v1.14.7-eksbuild.44"
    "metrics-server" = "v0.9.1-eksbuild.4"
  }
}

variable "admin_principal_arns" {
  description = "Principals IAM com acesso administrativo ao cluster, indexados por um nome estavel."
  type        = map(string)
  default     = {}
}

variable "viewer_principal_arns" {
  description = "Principals IAM com acesso somente leitura ao cluster, indexados por um nome estavel."
  type        = map(string)
  default     = {}
}

variable "namespace_editor_principals" {
  description = "Principals IAM com permissao de edicao restrita a namespaces, indexados por um nome estavel."
  type = map(object({
    principal_arn = string
    namespaces    = list(string)
  }))
  default = {}
}
