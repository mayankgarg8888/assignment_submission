terraform {
  backend "s3" {
    bucket = "terraform-state-bucket-19"   
    key    = "ec2-module/terraform.tfstate"            
    region = "ap-south-1"
    encrypt = true
    use_lockfile = true
  }
}
