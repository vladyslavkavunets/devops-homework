terraform {
  backend "s3" {
    bucket         = "vladyslavkavunets-tfstate-lesson-7"
    key            = "lesson-7/terraform.tfstate"
    region         = "us-west-2"
    dynamodb_table = "terraform-locks-lesson-7"
    encrypt        = true
  }
}
