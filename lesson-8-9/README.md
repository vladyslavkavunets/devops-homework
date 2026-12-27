# Lesson 8-9: CI/CD з Jenkins, Helm, Terraform і Argo CD

Проєкт автоматично збирає Docker-образ Django-застосунку, публікує його в реєстрі, оновлює тег у Helm-чарті та розгортає нову версію в Kubernetes.

## Схема CI/CD

```mermaid
flowchart LR
    dev[Розробник] -->|git push| app[Репозиторій devops-homework]
    app -->|опитування кожні 2 хв| jenkins[Jenkins]
    jenkins -->|запускає под-агент| kaniko[Kaniko збирає образ]
    kaniko -->|push| registry[(ECR)]
    kaniko --> git[Git оновлює тег у values.yaml]
    git -->|push у main| gitops[Репозиторій devops-homework-gitops]
    gitops -->|опитування щохвилини| argo[Argo CD]
    argo -->|синхронізація| k8s[Django у Kubernetes]
    registry -->|pull образу| k8s
```

## Структура проєкту

```
lesson-8-9/
├── main.tf                  # Провайдери та підключення модулів
├── backend.tf               # Бекенд для стейту (S3 + DynamoDB)
├── outputs.tf               # Загальні вихідні дані
├── Jenkinsfile              # Pipeline: збірка, push, оновлення тегу
├── app/                     # Django-застосунок і Dockerfile
├── modules/
│   ├── s3-backend/          # S3-бакет і DynamoDB для стейту
│   ├── vpc/                 # Мережа
│   ├── ecr/                 # Реєстр образів та IAM-роль для push
│   ├── eks/                 # Кластер Kubernetes, вузли, EBS CSI Driver
│   ├── jenkins/             # Jenkins через Helm
│   └── argo_cd/             # Argo CD через Helm
│       └── charts/          # Чарт з Application і Repository
├── charts/
│   └── django-app/          # Helm-чарт застосунку
└── local/                   # Запуск модулів jenkins та argo_cd у Docker Desktop
```

Argo CD стежить за копією чарта `charts/django-app` в окремому репозиторії [devops-homework-gitops](https://github.com/vladyslavkavunets/devops-homework-gitops). Саме там Jenkins змінює тег образу.

## Як працює pipeline

1. **Prepare** формує тег образу з номера збірки та коміту, наприклад `12-a1b2c3d`.
2. **Build and push image** збирає образ через Kaniko без Docker-демона і публікує його в реєстрі.
3. **Update Helm chart** змінює `repository` і `tag` у `values.yaml` GitOps-репозиторію та пушить зміни в `main`.

Після цього Argo CD бачить новий коміт і сам оновлює застосунок.

## Як застосувати Terraform в AWS

Потрібен GitHub-токен з правом **Contents: Read and write** лише для репозиторію `devops-homework-gitops`. Він передається через змінну середовища і не зберігається в коді.

```bash
read -s TF_VAR_github_token && export TF_VAR_github_token

mv backend.tf backend.tf.off
terraform init
terraform apply -target=module.eks -target=module.ecr -target=module.s3_backend
terraform apply
mv backend.tf.off backend.tf
terraform init -migrate-state

aws eks update-kubeconfig --region us-west-2 --name lesson-8-9-eks
helm repo add metrics-server https://kubernetes-sigs.github.io/metrics-server/
helm upgrade --install metrics-server metrics-server/metrics-server -n kube-system
```

Перший `apply` створює кластер, другий встановлює в нього Jenkins та Argo CD. Kaniko отримує доступ до ECR через IAM-роль, прив'язану до сервісного акаунта `jenkins-agent`, тому ключі AWS у Jenkins не потрібні.

Стейт Terraform містить токен GitHub і паролі, тому його не можна додавати в Git.

## Як перевірити Jenkins job

```bash
kubectl get svc jenkins -n jenkins
terraform output -raw jenkins_admin_password
```

1. Відкрити адресу з колонки `EXTERNAL-IP` на порту 8080 і увійти як `admin`.
2. Відкрити job `django-app` і натиснути **Build Now**. Після першого запуску нові коміти збираються автоматично.
3. Усі три етапи мають завершитися успішно, а в `devops-homework-gitops` має з'явитися коміт `Update django-app image to ...`.

## Як побачити результат в Argo CD

```bash
kubectl get svc argocd-server -n argocd
terraform output -raw argo_cd_admin_password
kubectl get application django-app -n argocd
kubectl get pods,svc,hpa -n django-app
```

1. Відкрити адресу сервісу `argocd-server` і увійти як `admin`.
2. Застосунок `django-app` має бути у стані **Synced** і **Healthy**. До першої збірки образу він чекає, бо образу ще немає в реєстрі.
3. Головна сторінка застосунку показує в полі `version` той самий тег, що й остання збірка Jenkins.

## Видалення

```bash
terraform destroy -target=module.argo_cd -target=module.jenkins
mv backend.tf backend.tf.off
terraform init -migrate-state
terraform destroy
mv backend.tf.off backend.tf
```

EKS, вузли, NAT Gateway і балансувальники тарифікуються щогодини, тому після перевірки ресурси потрібно видаляти.

## Перевірка без AWS-акаунта

### Jenkins та Argo CD у Docker Desktop

Замість ECR використовується локальний реєстр образів. Модулі `jenkins` і `argo_cd` ті самі, що й для AWS.

```bash
docker run -d --restart unless-stopped --name registry -p 5002:5000 registry:2

cd local
read -s TF_VAR_github_token && export TF_VAR_github_token
terraform init
terraform apply
```

| Сервіс | Адреса | Пароль для `admin` |
|---|---|---|
| Jenkins | http://localhost:8080 | `terraform output -raw jenkins_admin_password` |
| Argo CD | http://localhost:8081 | `terraform output -raw argo_cd_admin_password` |
| Django | http://localhost | |

Видалення: `terraform destroy` у папці `local` і `docker rm -f registry`.

### AWS-модулі на емуляторі Moto

Реальні ресурси в AWS при цьому не створюються. Moto не підтримує EKS Addons, тому EBS CSI Driver на ньому не перевіряється.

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
  -target=module.s3_backend -target=module.vpc -target=module.ecr \
  -target=module.eks.aws_eks_node_group.main \
  -target=module.eks.aws_iam_role_policy_attachment.ebs_csi
mv backend.tf.off backend.tf
docker stop moto
```
