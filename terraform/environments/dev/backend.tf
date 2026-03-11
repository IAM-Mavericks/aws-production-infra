terraform {
    backend "s3" {
        bucket = "prod-infra-tfstate-158988874502"
        key = "environments/dev/terraform.tfstate"
        region = "us-east-1"
        dynamodb_table = "prod-infra-tfstate-locks"
        encrypt = true
    }
}