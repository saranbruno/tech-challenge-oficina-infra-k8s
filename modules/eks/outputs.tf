output "cluster_name" {
  description = "Nome do cluster EKS."
  value       = aws_eks_cluster.this.name
}

output "cluster_arn" {
  description = "ARN do cluster EKS."
  value       = aws_eks_cluster.this.arn
}

output "cluster_version" {
  description = "Versao do Kubernetes do cluster."
  value       = aws_eks_cluster.this.version
}

output "cluster_endpoint" {
  description = "Endpoint da API do Kubernetes."
  value       = aws_eks_cluster.this.endpoint
}

output "cluster_certificate_authority_data" {
  description = "Certificado da autoridade do cluster, em base64."
  value       = aws_eks_cluster.this.certificate_authority[0].data
}

output "cluster_security_group_id" {
  description = "Security Group do cluster, aplicado tambem aos nos do managed node group."
  value       = aws_eks_cluster.this.vpc_config[0].cluster_security_group_id
}

output "oidc_issuer_url" {
  description = "URL do emissor OIDC do cluster."
  value       = aws_eks_cluster.this.identity[0].oidc[0].issuer
}

output "oidc_provider_arn" {
  description = "ARN do provedor OIDC usado pelo IRSA."
  value       = aws_iam_openid_connect_provider.cluster.arn
}

output "node_role_arn" {
  description = "Role IAM dos nos."
  value       = aws_iam_role.node.arn
}

output "node_group_name" {
  description = "Nome do managed node group."
  value       = aws_eks_node_group.default.node_group_name
}

output "ready" {
  description = "Marcador de dependencia: nos, addons e acessos prontos."
  value       = true

  depends_on = [
    aws_eks_node_group.default,
    aws_eks_addon.coredns,
    aws_eks_addon.metrics_server,
    aws_eks_access_policy_association.admin,
    aws_eks_access_policy_association.viewer,
  ]
}
