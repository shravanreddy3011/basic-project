terraform {
  backend "s3" {
    bucket       = "employee-management-terraform-state-406748280221"
    key          = "employee-management/dev/terraform.tfstate"
    region       = "us-east-1"
    encrypt      = true
    use_lockfile = true
  }
}