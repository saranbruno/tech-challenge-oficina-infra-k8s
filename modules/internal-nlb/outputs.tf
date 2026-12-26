output "load_balancer_arn" {
  description = "ARN do NLB interno."
  value       = aws_lb.this.arn
}

output "load_balancer_dns_name" {
  description = "DNS privado do NLB interno."
  value       = aws_lb.this.dns_name
}

output "listener_arn" {
  description = "Listener usado pela integracao privada do API Gateway."
  value       = aws_lb_listener.app.arn
}

output "target_group_arn" {
  description = "Target group da aplicacao, registrado pelo TargetGroupBinding do ambiente."
  value       = aws_lb_target_group.app.arn
}

output "security_group_id" {
  description = "Security Group do NLB."
  value       = aws_security_group.this.id
}
