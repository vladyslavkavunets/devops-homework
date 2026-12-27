terraform {
  backend "s3" {
    bucket         = "vladyslavkavunets-tfstate-final-project"
    key            = "final-project/terraform.tfstate"
    region         = "us-west-2"
    dynamodb_table = "terraform-locks-final-project"
    encrypt        = true
  }
}
