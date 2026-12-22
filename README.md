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
- AWS: VPC, EKS, EC2, ECR, API Gateway, Elastic Load Balancing, IAM, Secrets Manager, SES, SNS, CloudWatch e Amazon Data Firehose;
- Helm (provider `hashicorp/helm`) e provider `hashicorp/kubernetes` para os componentes e namespaces do cluster;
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

    PR -- "AssumeRoleWithWebIdentity<br/>sub: repo:dono@id/repo@id:pull_request" --> OIDC --> PLAN
    STG -- "sub: environment:homolog" --> OIDC --> HOM
    MAIN -- "sub: environment:production" --> OIDC --> PROD
    PLAN -- "plan shared e production" --> S3
    HOM -- "plan shared e apply homolog" --> S3
    PROD -- "apply shared e production" --> S3
```

O diagrama acima mostra a fundação da conta e o fluxo dos pipelines. O stack compartilhado provisiona a plataforma abaixo:

```mermaid
flowchart TB
    subgraph VPC["VPC 10.40.0.0/16 (duas AZs)"]
        subgraph PUB["Subnets públicas (10.40.0.0/20 e 10.40.16.0/20)"]
            NG["Managed node group c7i-flex.large<br/>mínimo 1, máximo 3<br/>IMDSv2, EBS gp3 criptografado"]
        end
        subgraph PRIV["Subnets privadas (10.40.128.0/20 e 10.40.144.0/20), sem rota para a internet"]
            CP["ENIs do plano de controle EKS"]
            VPCE["VPC Endpoint<br/>Secrets Manager"]
            SGL["Security Group da Function<br/>saída 443 ao endpoint e 5432 às subnets privadas"]
        end
        IGW["Internet Gateway"]
    end

    subgraph EKS["EKS 1.37 (autenticação por access entries)"]
        ADDONS["Addons gerenciados<br/>VPC CNI com prefix delegation, kube-proxy,<br/>CoreDNS, Metrics Server"]
        HELM["Helm com IRSA<br/>Cluster Autoscaler, AWS Load Balancer Controller,<br/>External Secrets Operator"]
        NS["Namespaces homolog e production"]
    end

    ECR[("ECR tech-challenge-oficina<br/>tags imutáveis, scan on push")]
    ASG["Auto Scaling Group do node group"]

    NG --> IGW
    NG --> CP
    HELM -- "SetDesiredCapacity" --> ASG --> NG
    NG -- "pull pela role do nó" --> ECR
    SGL --> VPCE
```

Os nós ficam em subnets públicas, sem NAT Gateway, e só recebem tráfego do próprio cluster; a justificativa e a mitigação estão na RFC de rede, no repositório da aplicação. A borda de cada ambiente (API Gateway, VPC Link e NLB interno) está em [Borda por ambiente](#borda-por-ambiente); a observabilidade é acrescentada aqui nos dias em que for criada.

## Estrutura

| Caminho | Conteúdo |
| --- | --- |
| `bootstrap/` | Fundação da conta, aplicada uma única vez localmente: bucket do state, OIDC do GitHub, roles por repositório e AWS Budget |
| `environments/shared/` | Infraestrutura compartilhada entre os ambientes, aplicada pela `main`: rede, EKS, addons, ECR e namespaces |
| `modules/network/` | VPC, subnets públicas e privadas, Internet Gateway, rotas, Security Group da Function e VPC Endpoint do Secrets Manager |
| `modules/eks/` | Cluster EKS, roles do cluster e dos nós, launch template, managed node group, addons gerenciados, provedor OIDC do IRSA e access entries |
| `modules/platform-addons/` | Roles IRSA e releases Helm do Cluster Autoscaler, do AWS Load Balancer Controller e do External Secrets Operator |
| `modules/ecr/` | Repositório ECR da aplicação com lifecycle policy |
| `modules/internal-nlb/` | NLB interno do ambiente, Security Group, target group `ip` da aplicação com verificação em `/up`, listener TCP e liberação da porta 8000 no Security Group do cluster |
| `modules/api-gateway/` | HTTP API, VPC Link e seu Security Group, JWT Authorizer do cliente, integração privada, rotas, stage `$default` com throttling e access logs JSON |
| `validation/node-scale-test.yaml` | Deployment temporário que força o Cluster Autoscaler a criar nós |
| `environments/homolog/` | Borda de homologação (NLB interno e HTTP API), aplicada pela `staging`; lê as saídas do `shared` pelo state remoto |
| `environments/production/` | Borda de produção, aplicada pela `main` |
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
- as condições de confiança usam o subject imutável do token OIDC do GitHub, `repo:<dono>@<id do dono>/<repositório>@<id do repositório>:...`, emitido por padrão nos repositórios novos; os identificadores numéricos são públicos e ficam nas variáveis `github_owner_id` e `repositories` (`gh api repos/<dono>/<repositório>/actions/oidc/customization/sub` mostra o prefixo esperado);
- AWS Budget `tc-oficina-mensal` com alertas em 50%, 80% e 100% do gasto real e em 100% da previsão.

A justificativa das permissões e o risco aceito estão na RFC de infraestrutura compartilhada e custo, no repositório da aplicação.

## Configuração do GitHub

Os valores vêm de `terraform -chdir=bootstrap output` e ficam como secrets, fora do código versionado. O ID da conta não é credencial e aparece nos ARNs dos logs de `plan` e `apply`; o que protege a conta é o trust OIDC restrito por repositório e environment:

| Escopo | Nome | Valor |
| --- | --- | --- |
| Repositório | `TF_STATE_BUCKET` | `state_bucket` |
| Repositório | `AWS_PLAN_ROLE_ARN` | `plan_role_arns["infra-k8s"]` |
| Environment `homolog` | `AWS_ROLE_ARN` | `environment_role_arns["infra-k8s-homolog"]` |
| Environment `production` | `AWS_ROLE_ARN` | `environment_role_arns["infra-k8s-production"]` |

Variável do repositório (não sensível):

| Nome | Valor |
| --- | --- |
| `CLUSTER_ADMIN_ROLE_NAMES` | Lista JSON com os nomes das roles IAM das pessoas que administram o cluster, por exemplo `["NomeDaRole"]`. Sem a variável, só os pipelines acessam o cluster |

O environment `homolog` aceita deploy somente da branch `staging`, e o `production` somente da `main`.

## Pipelines

| Evento | Jobs |
| --- | --- |
| Pull Request para `main` | `terraform fmt -check`, `init -backend=false` e `validate` em todos os stacks, `tflint`; `plan` de `shared` e `production` com a role somente leitura |
| Push em `staging` | validação; `plan` de `shared`; `plan` e `apply` de `homolog` |
| Merge em `main` | validação; `plan` e `apply` de `shared` e depois de `production` |
| Manual (`destroy.yml`) | `destroy` do stack escolhido, somente se o nome for repetido na confirmação; `homolog` a partir da `staging` e `shared` ou `production` a partir da `main` |

Para desligar o ambiente, destrua na ordem `homolog`, `production` e `shared`. O bootstrap não tem workflow de destroy, e o bucket do state é protegido por `prevent_destroy`.

## Plataforma Kubernetes

### Recursos do stack compartilhado

- VPC `10.40.0.0/16` em duas AZs, com subnets públicas para os nós e privadas para o plano de controle, o RDS e a Function. As subnets privadas não têm rota para a internet.
- VPC Interface Endpoint do Secrets Manager, com DNS privado, numa subnet privada; o Security Group da Function só sai para esse endpoint (443) e para as subnets privadas (5432). Como o DNS privado vale para toda a VPC, o Security Group do endpoint aceita 443 da Function e do Security Group do cluster, usado pelos nós e pelos pods (External Secrets Operator e Job de provisionamento do banco). O Security Group padrão da VPC fica sem regras.
- EKS 1.37, a versão padrão do EKS em 2026-12-17, com política de suporte `STANDARD` para não entrar em suporte estendido pago. Endpoint da API público e privado; a autenticação é feita somente por access entries.
- Managed node group `c7i-flex.large` (2 vCPU e 4 GiB; mínimo 1, máximo 3) em AL2023, com IMDSv2 obrigatório, volume gp3 criptografado e `maxPods` 110, habilitado pela prefix delegation do VPC CNI. A role dos nós tem `AmazonEKSWorkerNodePolicy`, `AmazonEKS_CNI_Policy` e `AmazonEC2ContainerRegistryPullOnly`.
- Addons gerenciados VPC CNI, kube-proxy, CoreDNS e Metrics Server, com versões fixadas.
- Releases Helm com IRSA: Cluster Autoscaler 9.61.0 (descoberta pelas tags do Auto Scaling Group, escala restrita aos grupos do próprio cluster, remoção de nó ocioso após 5 minutos), AWS Load Balancer Controller 3.8.0 (política IAM oficial da versão) e External Secrets Operator 2.15.0 (leitura apenas dos segredos com prefixo `tc-oficina/`).
- Namespaces `homolog` e `production`.
- ECR `tech-challenge-oficina` com tags imutáveis, scan on push, criptografia AES-256, expiração de imagens sem tag após 7 dias e retenção das 30 imagens mais recentes. `force_delete` permite o desligamento sob demanda.

### Acessos ao cluster

| Principal | Política de acesso |
| --- | --- |
| Role `tc-oficina-infra-k8s-production` (aplica o stack) | `AmazonEKSClusterAdminPolicy` |
| Roles listadas em `CLUSTER_ADMIN_ROLE_NAMES` | `AmazonEKSClusterAdminPolicy` |
| Roles `tc-oficina-infra-k8s-plan` e `-homolog` (somente plan do compartilhado) | `AmazonEKSAdminViewPolicy` |
| Roles `tc-oficina-infra-db-homolog` e `-production` (Job de provisionamento do banco) | `AmazonEKSEditPolicy` restrita ao namespace do próprio ambiente |

```bash
aws eks update-kubeconfig --name tc-oficina --region us-east-2
kubectl get nodes,pods -A
kubectl top nodes
```

### Teste de escala de nós

```bash
kubectl apply -f validation/node-scale-test.yaml
kubectl -n scale-test get pods -o wide -w
kubectl get nodes -w
kubectl delete -f validation/node-scale-test.yaml
```

Cada réplica reserva 1,2 vCPU; com três réplicas, o node group precisa de nós adicionais, que o Cluster Autoscaler cria e remove cerca de 5 minutos depois da exclusão do Deployment.

### Custo estimado

Com o stack compartilhado ligado em `us-east-2`, preços de tabela sob demanda: plano de controle EKS (US$ 0,10/h), um nó `c7i-flex.large` (US$ 0,0848/h), VPC Endpoint numa AZ (US$ 0,01/h), IPv4 público do nó (US$ 0,005/h) e 20 GiB de gp3, cerca de US$ 4,85 por dia, mais cerca de US$ 2,15 por dia a cada nó adicional criado pelo autoscaler.

A conta está no plano Free da AWS, que só aceita tipos de instância elegíveis ao Free Tier (`aws ec2 describe-instance-types --filters Name=free-tier-eligible,Values=true`): `t3.medium` é recusado em `RunInstances`, e `c7i-flex.large` é o tipo elegível com a mesma capacidade (2 vCPU e 4 GiB). Numa conta paga, `node_instance_type = "t3.medium"` reduz o custo do nó pela metade. A medição real fica no progresso do projeto.

## Borda por ambiente

Cada ambiente (`environments/homolog` e `environments/production`) cria a própria entrada pública, com os módulos `internal-nlb` e `api-gateway`:

```mermaid
flowchart LR
    Cliente["Cliente, administrador<br/>ou sistema externo"]

    subgraph APIGW["HTTP API tc-oficina-&lt;ambiente&gt; (stage $default)"]
        AUTHZ["JWT Authorizer customer-jwt<br/>issuer: URL do próprio HTTP API<br/>audience: tech-challenge-oficina-api"]
        RC["ANY /api/client/{proxy+}"]
        RO["ANY /api/admin/{proxy+}, POST /api/admin/auth/login,<br/>ANY /api/webhooks/{proxy+}, GET /docs,<br/>GET /docs/openapi.yaml, GET /up"]
        LOGS[("CloudWatch Logs<br/>/aws/apigateway/tc-oficina-&lt;ambiente&gt;")]
    end

    subgraph VPC["VPC compartilhada"]
        subgraph PRIV["Subnets privadas"]
            LINK["VPC Link<br/>SG: saída 80 para o NLB"]
            NLB["NLB interno tc-oficina-&lt;ambiente&gt;-nlb<br/>listener TCP 80<br/>SG: entrada 80 do VPC Link"]
        end
        TG["Target group tc-oficina-&lt;ambiente&gt;-app<br/>tipo ip, porta 8000, saúde em /up"]
    end

    Cliente --> APIGW
    RC -- "token válido" --> LINK
    RC -. "sem token ou inválido: 401" .-> Cliente
    AUTHZ --- RC
    RO --> LINK
    APIGW --> LOGS
    LINK --> NLB --> TG
```

| Rota | Authorizer | Destino |
| --- | --- | --- |
| `ANY /api/client/{proxy+}` | JWT do cliente | Aplicação, que revalida o token, o status do cliente e a posse da OS |
| `ANY /api/admin/{proxy+}` | - | Aplicação, que valida o JWT administrativo |
| `POST /api/admin/auth/login` | - | Aplicação, com limite reservado de autenticação |
| `ANY /api/webhooks/{proxy+}` | - | Aplicação, que valida a assinatura HMAC |
| `GET /docs`, `GET /docs/openapi.yaml`, `GET /up` | - | Aplicação |

Caminhos fora da tabela recebem 404 do próprio Gateway. As rotas da Function de autenticação (`POST /auth` e `/.well-known/*`) entram no Dia 10; o authorizer descobre o JWKS em `<issuer>/.well-known/openid-configuration`, publicado pela Function.

- **Throttling:** stage com rajada de 100 e 50 requisições por segundo; rotas de autenticação com rajada de 10 e 5 por segundo (hoje o login administrativo; `POST /auth` no Dia 10).
- **Access logs:** JSON com `requestId`, `requestTime`, `ip`, `httpMethod`, `routeKey`, `path`, `protocol`, `status`, `responseLength`, `responseLatency`, `integrationStatus`, `integrationLatency`, `integrationError` e `authorizerError`, retidos por 7 dias.
- **Isolamento de rede:** o NLB é interno e só aceita a porta 80 do Security Group do VPC Link; o Security Group do cluster só aceita a porta 8000 do Security Group do NLB.
- **Registro dos pods:** o target group é do tipo `ip`, e os pods da aplicação são registrados pelo `TargetGroupBinding` do AWS Load Balancer Controller no namespace do ambiente (Dia 9). Até lá, o Gateway devolve 503 nas rotas da aplicação.
- **Saídas usadas pelos outros repositórios:** `api_endpoint`, `jwt_issuer`, `jwt_audience`, `customer_jwks_url`, `api_execution_arn`, `target_group_arn`, `nlb_listener_arn`, `authorizer_id` e `access_log_group_name`.
- **Custo:** um NLB por ambiente, a US$ 0,0225 por hora mais o uso (LCU), enquanto o ambiente estiver ligado; HTTP API cobrado por requisição; VPC Link sem custo por hora.

## Desligamento e religamento

Para desligar o ambiente, rode `destroy.yml` na ordem: no `tech-challenge-oficina-infra-db`, `homolog` (a partir da `staging`) e `production` (a partir da `main`), depois `shared`; neste repositório, `homolog` e `production`, depois `shared`. Antes, confira que o cluster não tem LoadBalancer, volume ou outro recurso criado fora do Terraform.

Para religar, reexecute os últimos runs verdes do `terraform.yml`: `main` e depois `staging` deste repositório; em seguida `main` e depois `staging` do `infra-db`, que também reexecutam o Job de provisionamento dos schemas. Com o ambiente desligado, um push na `staging` falha ao aplicar `homolog`, porque o stack lê as saídas do `shared`.

## Validação local

```bash
terraform fmt -check -recursive
for dir in bootstrap environments/shared environments/homolog environments/production modules/network modules/eks modules/platform-addons modules/ecr modules/internal-nlb modules/api-gateway; do
  terraform -chdir="$dir" init -backend=false
  terraform -chdir="$dir" validate
done
tflint --init
tflint --recursive
```

## Situação

Fundação da conta e pipelines implementados e aplicados no Dia 2 da Fase 3; rede, EKS, addons, ECR e namespaces aplicados pela `main` no Dia 3, em 2026-12-18.

Validação do cluster em 2026-12-18:

- nó `c7i-flex.large` em `Ready`, `kubectl top nodes` respondendo pelo Metrics Server;
- Cluster Autoscaler, AWS Load Balancer Controller (2 réplicas), External Secrets Operator (controller, webhook e cert-controller), CoreDNS, VPC CNI e kube-proxy em `Running`;
- teste de escala de nós (`validation/node-scale-test.yaml`): `pod triggered scale-up: 1->3 (max: 3)` e os três pods em `Running` em 45 segundos; após a remoção do Deployment, `Scale-down: removing empty node` para os dois nós extras cerca de 5 minutos depois, voltando a um nó;
- acesso do pipeline do `infra-db` restrito ao namespace do próprio ambiente (`AmazonEKSEditPolicy`) e entrada 443 do cluster no VPC Endpoint do Secrets Manager, aplicados pela `main` no Dia 4, em 2026-12-19; o Job de provisionamento do banco concluiu nos dois namespaces;
- ECR: push e pull de imagem de teste, pull pelo nó do cluster, tag imutável recusando sobrescrita e scan no push `COMPLETE`; a imagem de teste foi apagada. As notificações entram no Dia 11 e a observabilidade nos Dias 12 e 13.

Borda de homologação aplicada pela `staging` no Dia 8, em 2026-12-22: HTTP API `tc-oficina-homolog` com as seis rotas da aplicação, stage `$default` com throttling (login administrativo com rajada 10 e 5/s, `429` comprovado com 40 requisições simultâneas), integração `HTTP_PROXY` pelo VPC Link (`AVAILABLE`), NLB interno `active` com listener TCP 80, target group `ip` na porta 8000 e access logs JSON no CloudWatch. As rotas da aplicação respondem `503` até os pods serem registrados (Dia 9). O JWT Authorizer e a rota `/api/client/{proxy+}` ficam desligados (`customer_jwt_authorizer_enabled = false`) até a Function publicar a descoberta OpenID no HTTP API (Dia 10): a AWS recusa criar o authorizer sem `<issuer>/.well-known/openid-configuration` respondendo.

A conta usada está no plano Free da AWS, limitado à região de origem `us-east-2` por uma Service Control Policy da AWS. O Amazon Data Firehose é negado por essa política, o que afeta o envio de métricas e logs ao New Relic previsto para o Dia 12.
