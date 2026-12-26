output "account_id" {
  description = "Conta AWS em que o stack e aplicado."
  value       = data.aws_caller_identity.current.account_id
}

output "region" {
  description = "Regiao AWS em que o stack e aplicado."
  value       = data.aws_region.current.region
}

output "caller_arn" {
  description = "Identidade usada pelo pipeline, comprovando a autenticacao OIDC."
  value       = data.aws_caller_identity.current.arn
}

output "vpc_id" {
  description = "ID da VPC compartilhada."
  value       = module.network.vpc_id
}

output "vpc_cidr_block" {
  description = "Bloco CIDR da VPC."
  value       = module.network.vpc_cidr_block
}

output "public_subnet_ids" {
  description = "Subnets publicas dos nos do EKS."
  value       = module.network.public_subnet_ids
}

output "private_subnet_ids" {
  description = "Subnets privadas do RDS e da Function."
  value       = module.network.private_subnet_ids
}

output "private_subnet_cidr_blocks" {
  description = "Blocos CIDR das subnets privadas."
  value       = module.network.private_subnet_cidr_blocks
}

output "lambda_security_group_id" {
  description = "Security Group da Function de autenticacao, usado pelo infra-db e pela Lambda."
  value       = module.network.lambda_security_group_id
}

output "cluster_name" {
  description = "Nome do cluster EKS."
  value       = module.eks.cluster_name
}

output "cluster_version" {
  description = "Versao do Kubernetes do cluster."
  value       = module.eks.cluster_version
}

output "cluster_endpoint" {
  description = "Endpoint da API do Kubernetes."
  value       = module.eks.cluster_endpoint
}

output "cluster_certificate_authority_data" {
  description = "Certificado da autoridade do cluster, em base64."
  value       = module.eks.cluster_certificate_authority_data
}

output "cluster_security_group_id" {
  description = "Security Group do cluster e dos nos, usado pelo infra-db para liberar o PostgreSQL."
  value       = module.eks.cluster_security_group_id
}

output "oidc_provider_arn" {
  description = "Provedor OIDC do cluster, usado pelas roles IRSA dos demais stacks."
  value       = module.eks.oidc_provider_arn
}

output "oidc_issuer_url" {
  description = "Emissor OIDC do cluster."
  value       = module.eks.oidc_issuer_url
}

output "node_group_name" {
  description = "Managed node group do cluster."
  value       = module.eks.node_group_name
}

output "addon_irsa_role_arns" {
  description = "Roles IRSA dos addons de plataforma."
  value       = module.platform_addons.irsa_role_arns
}

output "ecr_repository_url" {
  description = "URL do repositorio ECR da aplicacao."
  value       = module.ecr.repository_url
}

output "namespaces" {
  description = "Namespaces dos ambientes."
  value       = sort([for namespace in kubernetes_namespace_v1.environment : namespace.metadata[0].name])
}

output "deployer_groups" {
  description = "Grupo Kubernetes de entrega da aplicacao por namespace."
  value       = { for environment, binding in kubernetes_role_binding_v1.deployer : environment => binding.subject[0].name }
}
