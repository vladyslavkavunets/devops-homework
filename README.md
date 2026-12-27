# Фінальний проєкт: DevOps-інфраструктура з Terraform

VPC, EKS, RDS/Aurora, ECR, Jenkins, Argo CD, Prometheus і Grafana.

> Перевірено локально: AWS-модулі на емуляторі [Moto](https://docs.getmoto.org) (47 ресурсів, крім EKS Addon для EBS CSI, який Moto не підтримує), а Jenkins, Argo CD, моніторинг і застосунок у Kubernetes Docker Desktop. У реальному AWS проєкт не розгортався (немає акаунта).

## Архітектура

```
git push ─> Jenkins (Kaniko) ─> реєстр образів (ECR / локальний)
                 │
                 └─> GitOps-репозиторій ─> Argo CD ─> Django-застосунок (HPA 2–6) ─> PostgreSQL / RDS
                                                              │
                                       Prometheus <───────────┘ ─> Grafana
```

| Модуль | Що створює |
|---|---|
| `s3-backend` | S3-бакет і таблицю DynamoDB для стейту |
| `vpc` | VPC, публічні та приватні підмережі, Internet і NAT Gateway |
| `ecr` | Репозиторій образів та IAM-роль для push (IRSA) |
| `eks` | Кластер, node group, OIDC, EBS CSI driver |
| `rds` | RDS або Aurora (`use_aurora`), Security Group, Subnet і Parameter Group |
| `jenkins` | Jenkins з готовим pipeline `django-app` |
| `argo_cd` | Argo CD, Application і репозиторій GitOps (файл релізу `argo_cd.tf`) |
| `monitoring` | metrics-server, Prometheus, Grafana з дашбордом `Django App` |

## Безпека

- Вузли EKS і база розташовані в приватних підмережах.
- База приймає з'єднання лише з приватних підмереж.
- Пароль бази генерує і зберігає AWS Secrets Manager.
- Jenkins пушить образи в ECR через IRSA, без статичних ключів.
- GitHub-токен передається змінною `TF_VAR_github_token` і не зберігається в репозиторії.

## Запуск в AWS

```bash
export TF_VAR_github_token=<token>

mv backend.tf backend.tf.off
terraform init
terraform apply -target=module.s3_backend -target=module.vpc -target=module.eks -target=module.ecr -target=module.rds
terraform apply
mv backend.tf.off backend.tf
terraform init -migrate-state
aws eks update-kubeconfig --region us-west-2 --name final-project-eks
```

Щоб застосунок використовував RDS замість PostgreSQL у кластері, у `values.yaml` чарта з GitOps-репозиторію треба вказати `database.host` (значення `db_endpoint`), а також `config.POSTGRES_DB: app`, `config.POSTGRES_USER: dbadmin` і пароль із Secrets Manager у `secrets.POSTGRES_PASSWORD`.

## Локальний запуск

Потрібні Docker Desktop з увімкненим Kubernetes і локальний реєстр:

```bash
docker run -d --restart unless-stopped -p 5002:5000 --name registry registry:2

export TF_VAR_github_token=<token>
cd local
terraform init
terraform apply
```

Якщо metrics-server уже встановлений: `terraform apply -var install_metrics_server=false`.

## Перевірка AWS-модулів на Moto

```bash
docker run -d --rm --name moto -p 5001:5000 \
  -e MOTO_IAM_LOAD_MANAGED_POLICIES=true motoserver/moto:latest
echo "127.0.0.1 123456789012.localhost" | sudo tee -a /etc/hosts

export AWS_ACCESS_KEY_ID=testing AWS_SECRET_ACCESS_KEY=testing AWS_DEFAULT_REGION=us-west-2
for s in "" _S3 _DYNAMODB _STS _IAM; do export AWS_ENDPOINT_URL$s=http://127.0.0.1:5001; done
export AWS_ENDPOINT_URL_S3_CONTROL=http://localhost:5001
export TF_VAR_github_token=testing

mv backend.tf backend.tf.off
terraform init
terraform apply \
  -target=module.s3_backend -target=module.vpc -target=module.ecr -target=module.rds \
  -target=module.eks.aws_eks_node_group.main \
  -target=module.eks.aws_iam_role_policy_attachment.ebs_csi
mv backend.tf.off backend.tf
docker stop moto
```

## Перевірка

```bash
kubectl get all -n jenkins
kubectl get all -n argocd
kubectl get all -n monitoring

kubectl port-forward svc/jenkins 8080:8080 -n jenkins
kubectl port-forward svc/argocd-server 8081:443 -n argocd
kubectl port-forward svc/grafana 3000:80 -n monitoring
```

У Docker Desktop сервіси типу `LoadBalancer` вже доступні: Jenkins на http://localhost:8080, Argo CD на http://localhost:8081.

Паролі користувача `admin`:

```bash
terraform output -raw jenkins_admin_password
terraform output -raw argo_cd_admin_password
terraform output -raw grafana_admin_password
```

## CI/CD

1. У Jenkins запустити `django-app`. Надалі pipeline сам реагує на нові коміти.
2. Kaniko збирає образ із `Django/` і пушить його в реєстр.
3. Jenkins оновлює тег у GitOps-репозиторії.
4. Argo CD синхронізує застосунок у namespace `django-app`.

## Моніторинг і автомасштабування

У Grafana відкрити дашборд `Django App`. Навантаження для перевірки HPA:

```bash
kubectl run load -n django-app --image=busybox:1.37 --restart=Never -- \
  /bin/sh -c 'for i in $(seq 1 8); do while true; do wget -q -O /dev/null http://django-app; done & done; wait'
kubectl get hpa -n django-app -w
kubectl delete pod load -n django-app
```

## Видалення

```bash
terraform destroy
```

Для AWS зі стейтом у S3 спершу повернути стейт локально:

```bash
mv backend.tf backend.tf.off
terraform init -migrate-state
terraform destroy
mv backend.tf.off backend.tf
```

`destroy` видаляє також бакет і таблицю стейту, тому перед наступним запуском їх треба створити заново, починаючи з локального стейту.
