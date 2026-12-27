terraform {
  backend "s3" {
    bucket         = "vladyslavkavunets-tfstate-lesson-5"
    key            = "lesson-5/terraform.tfstate"
    region         = "us-west-2"
    dynamodb_table = "terraform-locks"
    encrypt        = true
  }
}
