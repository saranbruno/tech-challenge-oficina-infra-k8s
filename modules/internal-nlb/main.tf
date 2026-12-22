resource "aws_security_group" "this" {
  name        = "${var.name}-nlb"
  description = "NLB interno do ambiente: entrada do VPC Link e saida para os pods da aplicacao."
  vpc_id      = var.vpc_id

  tags = {
    Name = "${var.name}-nlb"
  }
}

resource "aws_vpc_security_group_ingress_rule" "listener" {
  for_each = var.allowed_source_security_group_ids

  security_group_id            = aws_security_group.this.id
  description                  = "Listener do NLB a partir de ${each.key}."
  ip_protocol                  = "tcp"
  from_port                    = var.listener_port
  to_port                      = var.listener_port
  referenced_security_group_id = each.value
}

resource "aws_vpc_security_group_egress_rule" "targets" {
  security_group_id            = aws_security_group.this.id
  description                  = "Pods da aplicacao e verificacao de saude."
  ip_protocol                  = "tcp"
  from_port                    = var.target_port
  to_port                      = var.target_port
  referenced_security_group_id = var.target_security_group_id
}

resource "aws_vpc_security_group_ingress_rule" "targets_from_nlb" {
  security_group_id            = var.target_security_group_id
  description                  = "Aplicacao a partir do NLB ${var.name}."
  ip_protocol                  = "tcp"
  from_port                    = var.target_port
  to_port                      = var.target_port
  referenced_security_group_id = aws_security_group.this.id
}

resource "aws_lb" "this" {
  name                             = "${var.name}-nlb"
  internal                         = true
  load_balancer_type               = "network"
  subnets                          = var.subnet_ids
  security_groups                  = [aws_security_group.this.id]
  enable_cross_zone_load_balancing = true
  enable_deletion_protection       = false

  tags = {
    Name = "${var.name}-nlb"
  }
}

resource "aws_lb_target_group" "app" {
  name                 = "${var.name}-app"
  vpc_id               = var.vpc_id
  target_type          = "ip"
  protocol             = "TCP"
  port                 = var.target_port
  deregistration_delay = 30

  health_check {
    protocol            = "HTTP"
    port                = "traffic-port"
    path                = var.health_check_path
    matcher             = "200"
    interval            = 10
    timeout             = 5
    healthy_threshold   = 2
    unhealthy_threshold = 2
  }

  tags = {
    Name = "${var.name}-app"
  }
}

resource "aws_lb_listener" "app" {
  load_balancer_arn = aws_lb.this.arn
  protocol          = "TCP"
  port              = var.listener_port

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.app.arn
  }
}
