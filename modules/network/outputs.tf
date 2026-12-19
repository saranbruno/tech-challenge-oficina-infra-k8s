output "vpc_id" {
  description = "ID da VPC."
  value       = aws_vpc.this.id
}

output "vpc_cidr_block" {
  description = "Bloco CIDR da VPC."
  value       = aws_vpc.this.cidr_block
}

output "availability_zones" {
  description = "Zonas de disponibilidade usadas."
  value       = local.azs
}

output "public_subnet_ids" {
  description = "Subnets publicas, usadas pelos nos do EKS."
  value       = aws_subnet.public[*].id
}

output "private_subnet_ids" {
  description = "Subnets privadas, usadas pelo plano de controle do EKS, pelo RDS e pela Function."
  value       = aws_subnet.private[*].id
}

output "private_subnet_cidr_blocks" {
  description = "Blocos CIDR das subnets privadas."
  value       = aws_subnet.private[*].cidr_block
}

output "lambda_security_group_id" {
  description = "Security Group da Function de autenticacao."
  value       = aws_security_group.lambda.id
}

output "secretsmanager_endpoint_id" {
  description = "ID do VPC Interface Endpoint do Secrets Manager."
  value       = aws_vpc_endpoint.secretsmanager.id
}

output "vpc_endpoints_security_group_id" {
  description = "Security Group dos VPC Interface Endpoints."
  value       = aws_security_group.vpc_endpoints.id
}
