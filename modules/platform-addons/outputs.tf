output "irsa_role_arns" {
  description = "Roles IRSA dos addons, por service account."
  value       = { for key, role in aws_iam_role.irsa : key => role.arn }
}

output "release_versions" {
  description = "Versoes instaladas dos charts dos addons."
  value = {
    "cluster-autoscaler"           = helm_release.cluster_autoscaler.version
    "aws-load-balancer-controller" = helm_release.aws_load_balancer_controller.version
    "external-secrets"             = helm_release.external_secrets.version
  }
}
