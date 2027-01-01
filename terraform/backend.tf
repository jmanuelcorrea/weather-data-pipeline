terraform {
  backend "s3" {
    bucket = "mi-terraform-state-backend-jm-2026"
    key = "sem11_proyecto_integrador_terraform/terraform.tfstate"
    region = "us-east-1"
    dynamodb_table = "terraform-state-locks"
    encrypt = true
  }
}