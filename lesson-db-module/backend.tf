terraform {
  backend "s3" {
    bucket         = "vladyslavkavunets-tfstate-lesson-db"
    key            = "lesson-db-module/terraform.tfstate"
    region         = "us-west-2"
    dynamodb_table = "terraform-locks-lesson-db"
    encrypt        = true
  }
}
