# Lesson 5: інфраструктура AWS на Terraform

Проєкт створює сховище для Terraform-стейту (S3 + DynamoDB), мережу (VPC) і репозиторій Docker-образів (ECR) у регіоні `us-west-2`.

## Структура проєкту

```
lesson-5/
├── main.tf                  # Провайдер і підключення модулів
├── backend.tf               # Бекенд для стейту (S3 + DynamoDB)
├── outputs.tf               # Загальні вихідні дані
├── modules/
│   ├── s3-backend/          # S3-бакет і таблиця DynamoDB
│   │   ├── s3.tf
│   │   ├── dynamodb.tf
│   │   ├── variables.tf
│   │   └── outputs.tf
│   ├── vpc/                 # Мережа
│   │   ├── vpc.tf
│   │   ├── routes.tf
│   │   ├── variables.tf
│   │   └── outputs.tf
│   └── ecr/                 # Репозиторій образів
│       ├── ecr.tf
│       ├── variables.tf
│       └── outputs.tf
└── README.md
```

## Модулі

### s3-backend

- S3-бакет для стейт-файлів із версіюванням, шифруванням AES256 і закритим публічним доступом.
- Таблиця DynamoDB з ключем `LockID`, яка блокує стейт під час одночасних запусків.
- Виводить URL бакета та ім'я таблиці.

### vpc

- VPC `10.0.0.0/16` у трьох зонах доступності.
- 3 публічні підмережі з виходом в інтернет через Internet Gateway.
- 3 приватні підмережі з виходом в інтернет через NAT Gateway.
- Окремі Route Tables для публічних і приватних підмереж.
- Один NAT Gateway на всі приватні підмережі, щоб зменшити витрати. Для production краще мати по одному в кожній зоні.

### ecr

- ECR-репозиторій з автоматичним скануванням образів після push.
- Політика доступу дозволяє push і pull лише поточному AWS-акаунту.
- Виводить URL репозиторію.

## Основні команди

```bash
terraform init
terraform plan
terraform apply
terraform destroy
```

## Перший запуск

Бакет для стейту створює сам проєкт, тому під час першого запуску бекенд тимчасово вимикається:

```bash
mv backend.tf backend.tf.off
terraform init
terraform plan
terraform apply
mv backend.tf.off backend.tf
terraform init -migrate-state
```

Після цього стейт зберігається в S3, а далі достатньо `terraform plan` і `terraform apply`.

## Видалення

`terraform destroy` видаляє також бакет і таблицю зі стейтом, тому спершу стейт треба повернути на локальний диск:

```bash
mv backend.tf backend.tf.off
terraform init -migrate-state
terraform destroy
mv backend.tf.off backend.tf
```

NAT Gateway тарифікується щогодини, тому після перевірки ресурси потрібно видаляти.

## Перевірка без AWS-акаунта

Код можна перевірити на локальному емуляторі AWS [Moto](https://docs.getmoto.org). Реальні ресурси в AWS при цьому не створюються.

```bash
docker run -d --rm --name moto -p 5001:5000 motoserver/moto:latest

export AWS_ACCESS_KEY_ID=testing
export AWS_SECRET_ACCESS_KEY=testing
export AWS_DEFAULT_REGION=us-west-2
export AWS_ENDPOINT_URL=http://127.0.0.1:5001
export AWS_ENDPOINT_URL_S3=http://127.0.0.1:5001
export AWS_ENDPOINT_URL_DYNAMODB=http://127.0.0.1:5001
export AWS_ENDPOINT_URL_STS=http://127.0.0.1:5001
export AWS_ENDPOINT_URL_IAM=http://127.0.0.1:5001
export AWS_ENDPOINT_URL_S3_CONTROL=http://localhost:5001

echo "127.0.0.1 123456789012.localhost" | sudo tee -a /etc/hosts
```

Далі в тому самому терміналі виконуються команди з розділу «Перший запуск». Для емулятора остання команда має додатковий параметр:

```bash
terraform init -migrate-state -backend-config="use_path_style=true"
```

Зупинити емулятор: `docker stop moto`.
