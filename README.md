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

Como a `staging` está sempre à frente da `main`, o stack compartilhado (`environments/shared`) é aplicado somente pela `main`, depois do Pull Request. Um push na `staging` apenas planeja o compartilhado e aplica `environments/homolog`; um merge na `main` aplica `environments/shared` e depois `environments/production`.

## Repositórios relacionados

| Repositório | Responsabilidade |
| --- | --- |
| `saranbruno/Tech-Challenge-Oficina` | Aplicação principal executando em Kubernetes e documentação arquitetural consolidada |
| `saranbruno/tech-challenge-oficina-lambda-auth` | Function Serverless de autenticação |
| `saranbruno/tech-challenge-oficina-infra-k8s` (este) | Infraestrutura Kubernetes, rede, API Gateway e observabilidade (Terraform) |
| `saranbruno/tech-challenge-oficina-infra-db` | Infraestrutura do banco de dados gerenciado (Terraform) |

## Arquitetura deste repositório

```mermaid
flowchart LR
    subgraph GitHub["GitHub Actions"]
        PR["Pull Request para main"]
        STG["push em staging<br/>environment homolog"]
        MAIN["merge em main<br/>environment production"]
    end

    subgraph AWS["Conta AWS (us-east-2)"]
        OIDC["IAM OIDC provider<br/>token.actions.githubusercontent.com"]
        PLAN["Role tc-oficina-infra-k8s-plan<br/>ReadOnlyAccess + lock do state"]
        HOM["Role tc-oficina-infra-k8s-homolog"]
        PROD["Role tc-oficina-infra-k8s-production"]
        S3[("S3 tc-oficina-tfstate-&lt;conta&gt;<br/>versionado, criptografado, lock nativo")]
        BUDGET["AWS Budget mensal<br/>alertas por e-mail"]
    end

    PR -- "AssumeRoleWithWebIdentity<br/>sub: pull_request" --> OIDC --> PLAN
    STG -- "sub: environment:homolog" --> OIDC --> HOM
    MAIN -- "sub: environment:production" --> OIDC --> PROD
    PLAN -- "plan shared e production" --> S3
    HOM -- "plan shared e apply homolog" --> S3
    PROD -- "apply shared e production" --> S3
```

O diagrama mostra o que já está implementado: a fundação da conta e o fluxo dos pipelines. Rede, cluster, API Gateway e observabilidade entram nos próximos dias e são acrescentados aqui conforme forem criados.

## Estrutura

| Caminho | Conteúdo |
| --- | --- |
| `bootstrap/` | Fundação da conta, aplicada uma única vez localmente: bucket do state, OIDC do GitHub, roles por repositório e AWS Budget |
| `environments/shared/` | Infraestrutura compartilhada entre os ambientes, aplicada pela `main` |
| `environments/homolog/` | Recursos exclusivos de homologação, aplicados pela `staging` |
| `environments/production/` | Recursos exclusivos de produção, aplicados pela `main` |
| `.github/workflows/terraform.yml` | Validação, plan e apply |
| `.github/workflows/destroy.yml` | Destruição manual e confirmada de um stack |

Os stacks usam backend S3 com `use_lockfile`; o bucket e a chave de cada state são informados no `terraform init`. As chaves seguem `infra-k8s/<stack>/terraform.tfstate`; o próprio bootstrap usa `bootstrap/terraform.tfstate`.

## Pré-requisitos

- Terraform 1.16.5 e tflint 0.66.0;
- AWS CLI v2 com um perfil administrativo da conta (somente para o bootstrap);
- GitHub CLI autenticado, para cadastrar environments e secrets.

## Bootstrap da conta (uma única vez)

O bucket do state precisa existir antes do primeiro `init`. Ele é criado pelo AWS CLI e, em seguida, importado e configurado pelo Terraform:

```bash
export AWS_PROFILE=tech-challenge
ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
BUCKET="tc-oficina-tfstate-${ACCOUNT_ID}"
aws s3api create-bucket --bucket "$BUCKET" --region us-east-2 --create-bucket-configuration LocationConstraint=us-east-2

cp bootstrap/terraform.tfvars.example bootstrap/terraform.tfvars
```

Edite `bootstrap/terraform.tfvars` com o nome do bucket e os e-mails do alerta. O arquivo é ignorado pelo Git e não deve ser versionado. Com `budget_alert_emails = []`, o budget é criado sem alertas; eles passam a existir no `apply` seguinte, depois de informado o e-mail. Depois:

```bash
terraform -chdir=bootstrap init -backend-config="bucket=${BUCKET}"
terraform -chdir=bootstrap plan -out=tfplan
terraform -chdir=bootstrap apply tfplan
terraform -chdir=bootstrap output
```

Recursos criados:

- bucket S3 do state com versionamento, criptografia SSE-S3, bloqueio de acesso público, `BucketOwnerEnforced`, política que nega transporte sem TLS e expiração de versões antigas após 90 dias;
- provedor OIDC `token.actions.githubusercontent.com`;
- para `tech-challenge-oficina-infra-k8s` e `tech-challenge-oficina-infra-db`: role de plan (`ReadOnlyAccess`, leitura do state e escrita apenas dos arquivos `.tflock` do próprio prefixo), aceita somente em `pull_request`; e roles de apply `homolog` e `production` (`AdministratorAccess`), aceitas somente nos GitHub Environments de mesmo nome do repositório;
- AWS Budget `tc-oficina-mensal` com alertas em 50%, 80% e 100% do gasto real e em 100% da previsão.

A justificativa das permissões e o risco aceito estão na RFC de infraestrutura compartilhada e custo, no repositório da aplicação.

## Configuração do GitHub

Os valores vêm de `terraform -chdir=bootstrap output` e ficam como secrets, para que o ID da conta não apareça nos logs públicos:

| Escopo | Nome | Valor |
| --- | --- | --- |
| Repositório | `TF_STATE_BUCKET` | `state_bucket` |
| Repositório | `AWS_PLAN_ROLE_ARN` | `plan_role_arns["infra-k8s"]` |
| Environment `homolog` | `AWS_ROLE_ARN` | `environment_role_arns["infra-k8s-homolog"]` |
| Environment `production` | `AWS_ROLE_ARN` | `environment_role_arns["infra-k8s-production"]` |

O environment `homolog` aceita deploy somente da branch `staging`, e o `production` somente da `main`.

## Pipelines

| Evento | Jobs |
| --- | --- |
| Pull Request para `main` | `terraform fmt -check`, `init -backend=false` e `validate` em todos os stacks, `tflint`; `plan` de `shared` e `production` com a role somente leitura |
| Push em `staging` | validação; `plan` de `shared`; `plan` e `apply` de `homolog` |
| Merge em `main` | validação; `plan` e `apply` de `shared` e depois de `production` |
| Manual (`destroy.yml`) | `destroy` do stack escolhido, somente se o nome for repetido na confirmação; `homolog` a partir da `staging` e `shared` ou `production` a partir da `main` |

Para desligar o ambiente, destrua na ordem `homolog`, `production` e `shared`. O bootstrap não tem workflow de destroy, e o bucket do state é protegido por `prevent_destroy`.

## Validação local

```bash
terraform fmt -check -recursive
for dir in bootstrap environments/shared environments/homolog environments/production; do
  terraform -chdir="$dir" init -backend=false
  terraform -chdir="$dir" validate
done
tflint --init
tflint --recursive
```

## Situação

Fundação da conta e pipelines implementados no Dia 2 da Fase 3. O cluster entra no Dia 3, o API Gateway no Dia 8, as notificações no Dia 11 e a observabilidade nos Dias 12 e 13.
