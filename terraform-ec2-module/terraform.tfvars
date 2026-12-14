aws_region = "us-east-1"

global_tags = {
  Project    = "assignment"
  ManagedBy  = "Terraform"
}

instances = {
  "web-server" = {
    instance_type    = "t3.micro"
    ami              = "ami-088eb9d59b000755d" 
    key_name         = "web-keypair"
    root_volume_type = "gp3"
    root_volume_size = 20
    root_volume_iops = null
    environment = "dev"
    owner       = "frontend-team"
    prevent_destroy = false
  }

  "app-server" = {
    instance_type    = "t3.nano"
    ami              = "ami-0c02fb55956c7d316"
    key_name         = "app-keypair"

    root_volume_type = "gp2"
    root_volume_size = 21
    root_volume_iops = null

    environment = "staging"
    owner       = "backend-team"

    prevent_destroy = false
  }

  "db-server" = {
    instance_type    = "t3.medium"
    ami              = "ami-0c02fb55956c7d316"
    key_name         = "db-keypair"

    root_volume_type = "io2"
    root_volume_size = 22
    root_volume_iops = 3000   # required for io2

    environment = "prod"
    owner       = "dba-team"

    prevent_destroy = true    # ← triggers the lifecycle guard
  }

  "cache-server" = {
    instance_type    = "t3.large"
    ami              = "ami-0c02fb55956c7d316"
    key_name         = "cache-keypair"

    root_volume_type = "gp3"
    root_volume_size = 23
    root_volume_iops = null

    environment = "prod"
    owner       = "infra-team"

    prevent_destroy = false
  }

  "analytics-server" = {
    instance_type    = "t3.xlarge"
    ami              = "ami-0c02fb55956c7d316"
    key_name         = "analytics-keypair"

    root_volume_type = "st1"
    root_volume_size = 24
    root_volume_iops = null

    environment = "prod"
    owner       = "data-team"

    prevent_destroy = false
  }

}
