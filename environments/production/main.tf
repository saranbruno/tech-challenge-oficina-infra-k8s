data "aws_caller_identity" "current" {}

data "aws_region" "current" {}

data "terraform_remote_state" "shared" {
  backend = "s3"

  config = {
    bucket = var.state_bucket
    key    = "infra-k8s/shared/terraform.tfstate"
    region = var.aws_region
  }
}

locals {
  environment = "production"
  name        = "tc-oficina-${local.environment}"
  shared      = data.terraform_remote_state.shared.outputs
}

module "internal_nlb" {
  source = "../../modules/internal-nlb"

  name                     = local.name
  vpc_id                   = local.shared.vpc_id
  subnet_ids               = local.shared.private_subnet_ids
  target_security_group_id = local.shared.cluster_security_group_id
  allowed_source_security_group_ids = {
    vpc_link = module.api_gateway.vpc_link_security_group_id
  }
}

module "api_gateway" {
  source = "../../modules/api-gateway"

  name                  = local.name
  environment           = local.environment
  vpc_id                = local.shared.vpc_id
  subnet_ids            = local.shared.private_subnet_ids
  nlb_listener_arn      = module.internal_nlb.listener_arn
  nlb_security_group_id = module.internal_nlb.security_group_id
  jwt_audience          = var.jwt_audience

  customer_jwt_authorizer_enabled = var.customer_jwt_authorizer_enabled
}

module "application_runtime" {
  source = "../../modules/application-runtime"

  name               = local.name
  environment        = local.environment
  cluster_name       = local.shared.cluster_name
  oidc_provider_arn  = local.shared.oidc_provider_arn
  oidc_issuer_url    = local.shared.oidc_issuer_url
  delivery_role_name = "tc-oficina-app-${local.environment}"
  deployer_group     = "oficina:${local.environment}:deployers"
}
