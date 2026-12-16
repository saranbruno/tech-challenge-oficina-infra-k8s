# tech-challenge-oficina-infra-k8s

Infraestrutura Kubernetes em Terraform do Sistema Integrado de Atendimento e Execução de Serviços da oficina mecânica. Faz parte da Fase 3 do Tech Challenge (Grupo 55, Bruno da Silva Saran).

## Propósito

Provisionar na AWS a plataforma onde a aplicação executa e por onde ela é acessada:

- fundação da conta: state remoto do Terraform, acesso da CI via OIDC, roles por repositório e alerta de orçamento;
- rede (VPC em duas zonas de disponibilidade);
- cluster Amazon EKS com managed node group e Cluster Autoscaler;
- componentes do cluster: Metrics Server, AWS Load Balancer Controller e External Secrets Operator;
- Amazon ECR para a imagem da aplicação;
- AWS API Gateway HTTP API por ambiente, com VPC Link, NLB interno e JWT Authorizer;
- permissões de notificação (Amazon SES e Amazon SNS) para a aplicação;
- observabilidade como código no New Relic: agentes do cluster, dashboards, alertas e monitores de uptime.

## Tecnologias

- Terraform com state em Amazon S3 e lock nativo;
- AWS: VPC, EKS, EC2, ECR, API Gateway, Elastic Load Balancing, IAM, Secrets Manager, SES, SNS, CloudWatch e Kinesis Data Firehose;
- Helm para os componentes do cluster;
- New Relic (provider Terraform `newrelic`);
- GitHub Actions com OIDC para CI/CD.

## Branches e ambientes

| Branch | Ambiente | Deploy |
| --- | --- | --- |
| `staging` | homologação | automático a cada push |
| `main` | produção | automático após merge do Pull Request |

`staging` é a branch de trabalho e recebe os commits diretamente; `main` é protegida e recebe alterações somente por Pull Request de `staging`. Nenhuma das duas aceita force push ou deleção. A infraestrutura base (rede, cluster e ECR) é compartilhada entre os ambientes; namespaces, API Gateway e target groups são separados por ambiente.

## Repositórios relacionados

| Repositório | Responsabilidade |
| --- | --- |
| `saranbruno/Tech-Challenge-Oficina` | Aplicação principal executando em Kubernetes e documentação arquitetural consolidada |
| `saranbruno/tech-challenge-oficina-lambda-auth` | Function Serverless de autenticação |
| `saranbruno/tech-challenge-oficina-infra-k8s` (este) | Infraestrutura Kubernetes, rede, API Gateway e observabilidade (Terraform) |
| `saranbruno/tech-challenge-oficina-infra-db` | Infraestrutura do banco de dados gerenciado (Terraform) |

## Situação

Repositório criado no Dia 1 da Fase 3. A fundação da conta e os pipelines entram no Dia 2, o cluster no Dia 3, o API Gateway no Dia 8, as notificações no Dia 11 e a observabilidade nos Dias 12 e 13. As instruções de execução e o diagrama da arquitetura deste repositório são atualizados a cada etapa.
