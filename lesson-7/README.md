# Lesson 7: EKS, ECR і Helm-чарт для Django

Terraform створює мережу, кластер Kubernetes (EKS) і репозиторій образів (ECR), а Helm-чарт розгортає в кластері Django-застосунок із теми 4.

## Структура проєкту

```
lesson-7/
├── main.tf                  # Провайдер і підключення модулів
├── backend.tf               # Бекенд для стейту (S3 + DynamoDB)
├── outputs.tf               # Загальні вихідні дані
├── modules/
│   ├── s3-backend/          # S3-бакет і таблиця DynamoDB для стейту
│   ├── vpc/                 # VPC, підмережі, Internet Gateway, NAT Gateway
│   ├── ecr/                 # Репозиторій Docker-образів
│   └── eks/                 # Кластер Kubernetes, група вузлів, IAM-ролі
└── charts/
    └── django-app/
        ├── Chart.yaml
        ├── values.yaml      # Параметри образу, сервісу, конфігурації та HPA
        └── templates/
            ├── deployment.yaml
            ├── service.yaml
            ├── configmap.yaml
            ├── hpa.yaml
            ├── secret.yaml
            ├── postgres.yaml
            └── migrate-job.yaml
```

## Модулі Terraform

- **s3-backend**: бакет для стейту з версіюванням і шифруванням, таблиця DynamoDB для блокування.
- **vpc**: мережа `10.0.0.0/16`, 3 публічні та 3 приватні підмережі. Теги `kubernetes.io/role/elb` дозволяють Kubernetes створювати балансувальники.
- **ecr**: репозиторій `lesson-7-django-app` зі скануванням образів після push.
- **eks**: кластер `lesson-7-eks` і група з 2–3 вузлів `t3.medium` у приватних підмережах. Вузли мають право читати образи з ECR.

## Helm-чарт

- **Deployment** запускає Django через gunicorn і отримує змінні середовища через `envFrom`.
- **Service** типу `LoadBalancer` відкриває застосунок назовні на порту 80.
- **HPA** тримає від 2 до 6 подів і додає нові, коли середнє навантаження CPU перевищує 70%.
- **ConfigMap** містить змінні середовища з теми 4.
- **Secret** містить пароль бази та ключ Django, щоб не зберігати їх у ConfigMap.
- **PostgreSQL** працює в одному поді з тимчасовим сховищем: після перезапуску пода дані зникають. Для production потрібна керована база, наприклад RDS.
- **Job** виконує міграції після встановлення та оновлення чарта.

Значення в `secrets` навчальні. Для реального середовища їх треба замінити під час встановлення.

## Розгортання в AWS

### 1. Інфраструктура

Бакет для стейту створює сам проєкт, тому під час першого запуску бекенд тимчасово вимикається:

```bash
mv backend.tf backend.tf.off
terraform init
terraform plan
terraform apply
mv backend.tf.off backend.tf
terraform init -migrate-state
```

### 2. Доступ до кластера

```bash
aws eks update-kubeconfig --region us-west-2 --name lesson-7-eks
kubectl get nodes
```

### 3. Docker-образ в ECR

```bash
ECR_URL=$(terraform output -raw ecr_repository_url)

aws ecr get-login-password --region us-west-2 \
  | docker login --username AWS --password-stdin "${ECR_URL%%/*}"

docker build --platform linux/amd64 -t "$ECR_URL:1.0.0" \
  "https://github.com/vladyslavkavunets/devops-homework.git#lesson-4"
docker push "$ECR_URL:1.0.0"
```

### 4. Metrics Server і застосунок

```bash
helm repo add metrics-server https://kubernetes-sigs.github.io/metrics-server/
helm upgrade --install metrics-server metrics-server/metrics-server -n kube-system

helm upgrade --install django-app ./charts/django-app \
  --set image.repository="$ECR_URL" \
  --set secrets.POSTGRES_PASSWORD="<пароль>" \
  --set secrets.DJANGO_SECRET_KEY="<ключ>"

kubectl get pods,svc,hpa
```

Адреса застосунку вказана в колонці `EXTERNAL-IP` сервісу `django-app`.

## Видалення

Спочатку видаляється чарт, щоб AWS прибрав балансувальник, а потім інфраструктура:

```bash
helm uninstall django-app
mv backend.tf backend.tf.off
terraform init -migrate-state
terraform destroy
mv backend.tf.off backend.tf
```

EKS, вузли, NAT Gateway і балансувальник тарифікуються щогодини, тому після перевірки ресурси потрібно видаляти.

## Перевірка без AWS-акаунта

Terraform-код можна перевірити на емуляторі [Moto](https://docs.getmoto.org), а Helm-чарт у локальному Kubernetes, наприклад у Docker Desktop. Реальні ресурси в AWS при цьому не створюються, а образ не завантажується в ECR.

### Terraform

```bash
docker run -d --rm --name moto -p 5001:5000 \
  -e MOTO_IAM_LOAD_MANAGED_POLICIES=true motoserver/moto:latest

echo "127.0.0.1 123456789012.localhost" | sudo tee -a /etc/hosts

export AWS_ACCESS_KEY_ID=testing
export AWS_SECRET_ACCESS_KEY=testing
export AWS_DEFAULT_REGION=us-west-2
for s in "" _S3 _DYNAMODB _STS _IAM; do export AWS_ENDPOINT_URL$s=http://127.0.0.1:5001; done
export AWS_ENDPOINT_URL_S3_CONTROL=http://localhost:5001

mv backend.tf backend.tf.off
terraform init
terraform apply
terraform destroy
mv backend.tf.off backend.tf
docker stop moto
```

### Helm

```bash
kubectl config use-context docker-desktop

docker build -t django-app:1.0.0 \
  "https://github.com/vladyslavkavunets/devops-homework.git#lesson-4"

helm repo add metrics-server https://kubernetes-sigs.github.io/metrics-server/
helm upgrade --install metrics-server metrics-server/metrics-server -n kube-system \
  --set "args={--kubelet-insecure-tls}"

helm upgrade --install django-app ./charts/django-app
kubectl get pods,svc,hpa
curl http://localhost
```

### Перевірка HPA

```bash
kubectl run load --image=busybox:1.37 --restart=Never -- sh -c \
  'for i in 1 2 3 4; do while true; do wget -q -O /dev/null http://django-app; done & done; wait'
kubectl get hpa django-app --watch
kubectl delete pod load
```
