terraform {
  backend "s3" {
    bucket         = "vladyslavkavunets-tfstate-lesson-8-9"
    key            = "lesson-8-9/terraform.tfstate"
    region         = "us-west-2"
    dynamodb_table = "terraform-locks-lesson-8-9"
    encrypt        = true
  }
}
