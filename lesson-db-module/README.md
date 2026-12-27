# Універсальний Terraform-модуль для баз даних

Модуль `rds` створює звичайну RDS-базу або Aurora-кластер залежно від змінної `use_aurora`. Підтримуються PostgreSQL і MySQL.

В обох випадках модуль також створює DB Subnet Group, Security Group і Parameter Group.

| `use_aurora` | Що створюється |
|---|---|
| `false` | один `aws_db_instance` |
| `true` | `aws_rds_cluster`, один writer і за потреби репліки |

## Приклади використання

### Звичайна RDS з PostgreSQL

```hcl
module "rds" {
  source              = "./modules/rds"
  name                = "my-db"
  vpc_id              = module.vpc.vpc_id
  subnet_ids          = module.vpc.private_subnet_ids
  allowed_cidr_blocks = ["10.0.0.0/16"]
}
```

### Aurora PostgreSQL з реплікою

```hcl
module "rds" {
  source              = "./modules/rds"
  name                = "my-db"
  use_aurora          = true
  multi_az            = true
  vpc_id              = module.vpc.vpc_id
  subnet_ids          = module.vpc.private_subnet_ids
  allowed_cidr_blocks = ["10.0.0.0/16"]
}
```

### MySQL зі своїми параметрами

```hcl
module "rds" {
  source              = "./modules/rds"
  name                = "my-db"
  engine              = "mysql"
  engine_version      = "8.4"
  vpc_id              = module.vpc.vpc_id
  subnet_ids          = module.vpc.private_subnet_ids
  allowed_cidr_blocks = ["10.0.0.0/16"]

  parameters = {
    max_connections = "200"
  }
}
```

## Як змінити налаштування

| Що змінити | Як |
|---|---|
| RDS на Aurora або навпаки | `use_aurora = true` або `false` |
| Тип бази | `engine = "postgres"` або `"mysql"` разом із відповідною `engine_version` |
| Версію | `engine_version`, наприклад `"16"` або `"17"` для PostgreSQL, `"8.4"` для MySQL, `"8.0"` для Aurora MySQL |
| Клас інстансу | `instance_class`, наприклад `"db.r6g.large"` |
| Відмовостійкість | `multi_az = true` |
| Кількість реплік Aurora | `aurora_replica_count` |
| Параметри бази | `parameters = { work_mem = "8192" }` |

Зміна `use_aurora` або `engine` видаляє стару базу і створює нову, порожню. Перед цим потрібно зробити резервну копію даних.

Оновлення основної версії наявної бази модуль не вмикає автоматично, щоб уникнути випадкового простою.

## Параметри бази

| Тип | Параметри за замовчуванням |
|---|---|
| PostgreSQL | `max_connections = 100`, `log_statement = ddl`, `work_mem = 4096` |
| MySQL | `max_connections = 100`, `slow_query_log = 1`, `long_query_time = 2` |

`log_statement` і `work_mem` існують лише в PostgreSQL, тому для MySQL модуль використовує відповідні йому параметри.

## Змінні модуля

| Змінна | Тип | За замовчуванням | Опис |
|---|---|---|---|
| `name` | `string` | обов’язкова | Префікс назв бази та пов'язаних ресурсів |
| `use_aurora` | `bool` | `false` | `true` створює Aurora-кластер, `false` звичайну RDS-базу |
| `engine` | `string` | `"postgres"` | Тип бази: `postgres` або `mysql`. Для Aurora модуль сам вибирає сумісний варіант |
| `engine_version` | `string` | `"17"` | Версія бази, наприклад `17` для PostgreSQL або `8.4` для MySQL |
| `instance_class` | `string` | `"db.t3.medium"` | Клас інстансу |
| `multi_az` | `bool` | `false` | Резервна копія в іншій зоні доступності, для Aurora додає репліку |
| `aurora_replica_count` | `number` | `0` | Кількість реплік для читання в Aurora |
| `vpc_id` | `string` | обов’язкова | ID мережі, де створюється база |
| `subnet_ids` | `list(string)` | обов’язкова | Підмережі для бази, щонайменше у двох зонах доступності |
| `allowed_cidr_blocks` | `list(string)` | `[]` | Діапазони адрес, яким дозволено підключатися |
| `allowed_security_group_ids` | `list(string)` | `[]` | Security Groups, яким дозволено підключатися |
| `port` | `number` | `null` | Порт. Якщо не вказано, 5432 для PostgreSQL або 3306 для MySQL |
| `db_name` | `string` | `"app"` | Назва початкової бази даних |
| `master_username` | `string` | `"dbadmin"` | Ім'я головного користувача |
| `master_password` | `string` | `null` | Пароль. Якщо не вказано, його створює і зберігає AWS Secrets Manager |
| `parameters` | `map(string)` | `{}` | Параметри бази, які доповнюють або замінюють стандартні |
| `parameter_group_family` | `string` | `null` | Сімейство Parameter Group. Якщо не вказано, визначається за типом і версією |
| `allocated_storage` | `number` | `20` | Початковий розмір диска RDS у ГіБ. Для Aurora не використовується |
| `max_allocated_storage` | `number` | `100` | Межа автоматичного збільшення диска RDS у ГіБ. Для Aurora не використовується |
| `backup_retention_period` | `number` | `7` | Скільки днів зберігати резервні копії |
| `deletion_protection` | `bool` | `false` | Захист від видалення |
| `skip_final_snapshot` | `bool` | `true` | Не робити фінальний знімок під час видалення |
| `apply_immediately` | `bool` | `false` | Застосовувати зміни одразу, а не у вікно обслуговування |
| `tags` | `map(string)` | `{}` | Додаткові теги для всіх ресурсів |

## Вихідні значення

| Вихідне значення | Опис |
|---|---|
| `endpoint` | Адреса для читання і запису |
| `reader_endpoint` | Адреса для читання. Для RDS збігається з основною |
| `port` | Порт |
| `database_name` | Назва бази даних |
| `engine` | Тип створеної бази |
| `security_group_id` | ID групи безпеки |
| `subnet_group_name` | Назва групи підмереж |
| `parameter_group_name` | Назва групи параметрів |
| `master_user_secret_arn` | ARN секрету з паролем. Порожній, якщо пароль передано вручну |

## Структура проєкту

```
lesson-db-module/
├── main.tf                  # Провайдери та підключення модулів
├── backend.tf               # Бекенд для стейту (S3 + DynamoDB)
├── outputs.tf               # Загальні вихідні дані
├── Jenkinsfile              # Pipeline для Django-застосунку
├── app/                     # Django-застосунок
├── modules/
│   ├── rds/
│   │   ├── rds.tf           # Звичайна RDS-база
│   │   ├── aurora.tf        # Aurora-кластер
│   │   ├── shared.tf        # Спільні ресурси та вибір параметрів
│   │   ├── variables.tf
│   │   └── outputs.tf
│   ├── s3-backend/          # S3-бакет і DynamoDB для стейту
│   ├── vpc/                 # Мережа
│   ├── ecr/                 # Реєстр образів
│   ├── eks/                 # Кластер Kubernetes
│   ├── jenkins/             # Jenkins через Helm
│   └── argo_cd/             # Argo CD через Helm
├── charts/
│   └── django-app/          # Helm-чарт застосунку
└── local/                   # Запуск Jenkins та Argo CD у Docker Desktop
```

## Запуск в AWS

Лише мережа і база даних:

```bash
export TF_VAR_github_token=unused

mv backend.tf backend.tf.off
terraform init
terraform apply -target=module.vpc -target=module.rds
```

Щоб створити Aurora замість RDS, треба додати `-var use_aurora=true`.

Увесь проєкт разом із Jenkins та Argo CD потребує справжнього GitHub-токена у `TF_VAR_github_token`:

```bash
terraform apply -target=module.s3_backend -target=module.eks -target=module.ecr -target=module.rds
terraform apply
mv backend.tf.off backend.tf
terraform init -migrate-state
```

Пароль від бази:

```bash
aws secretsmanager get-secret-value --query SecretString --output text \
  --secret-id "$(terraform output -raw db_secret_arn)"
```

## Видалення

Якщо стейт уже перенесено в S3, спершу його треба повернути на локальний диск:

```bash
mv backend.tf backend.tf.off
terraform init -migrate-state
terraform destroy
mv backend.tf.off backend.tf
```

База, NAT Gateway і EKS тарифікуються щогодини, тому після перевірки ресурси потрібно видаляти.

## Перевірка без AWS-акаунта

Модуль можна перевірити на емуляторі [Moto](https://docs.getmoto.org). Реальні ресурси в AWS при цьому не створюються.

Moto дає всім базам однаковий внутрішній ID, тому RDS потрібно видалити перед створенням Aurora. У справжньому AWS це не потрібно.

```bash
docker run -d --rm --name moto -p 5001:5000 motoserver/moto:latest

export AWS_ACCESS_KEY_ID=testing AWS_SECRET_ACCESS_KEY=testing AWS_DEFAULT_REGION=us-west-2
for s in "" _STS _IAM; do export AWS_ENDPOINT_URL$s=http://127.0.0.1:5001; done
export TF_VAR_github_token=testing

mv backend.tf backend.tf.off
terraform init
terraform apply -target=module.vpc -target=module.rds
terraform destroy -target=module.vpc -target=module.rds
terraform apply -target=module.vpc -target=module.rds -var use_aurora=true
terraform destroy -target=module.vpc -target=module.rds -var use_aurora=true
mv backend.tf.off backend.tf
docker stop moto
```
