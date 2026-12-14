terraform {
  required_version = ">= 1.3.0" 

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 5.0"
    }
  }
}

locals {
  normal_instances    = { for k, v in var.instances : k => v if !v.prevent_destroy }
  protected_instances = { for k, v in var.instances : k => v if v.prevent_destroy }

  _guard = length(local.protected_instances) <= 1 ? true : tobool(
    "ERROR: At most one instance may have prevent_destroy = true. Got: ${join(", ", keys(local.protected_instances))}"
  )
}

resource "aws_instance" "normal" {
  for_each = local.normal_instances

  ami           = each.value.ami
  instance_type = each.value.instance_type
  key_name      = each.value.key_name

  subnet_id              = each.value.subnet_id
  vpc_security_group_ids = length(each.value.vpc_security_group_ids) > 0 ? each.value.vpc_security_group_ids : null

  root_block_device {
    volume_type           = each.value.root_volume_type
    volume_size           = each.value.root_volume_size
    iops                  = each.value.root_volume_iops
    delete_on_termination = true

    tags = merge(
      var.global_tags,
      {
        Name        = "${each.key}-root"
        Environment = each.value.environment
        Owner       = each.value.owner
      }
    )
  }

  tags = merge(
    var.global_tags,
    {
      Name        = each.key
      Environment = each.value.environment
      Owner       = each.value.owner
    }
  )

  lifecycle {
    ignore_changes = [
      ami,
    ]
  }
}

resource "aws_instance" "protected" {
  for_each = local.protected_instances

  ami           = each.value.ami
  instance_type = each.value.instance_type
  key_name      = each.value.key_name

  subnet_id              = each.value.subnet_id
  vpc_security_group_ids = length(each.value.vpc_security_group_ids) > 0 ? each.value.vpc_security_group_ids : null

  root_block_device {
    volume_type           = each.value.root_volume_type
    volume_size           = each.value.root_volume_size
    iops                  = each.value.root_volume_iops
    delete_on_termination = true

    tags = merge(
      var.global_tags,
      {
        Name        = "${each.key}-root"
        Environment = each.value.environment
        Owner       = each.value.owner
      }
    )
  }

  tags = merge(
    var.global_tags,
    {
      Name        = each.key
      Environment = each.value.environment
      Owner       = each.value.owner
    }
  )

  lifecycle {
    prevent_destroy = true

    ignore_changes = [ami]
  }
}

locals {
  all_instances = merge(
    { for k, v in aws_instance.normal : k => v },
    { for k, v in aws_instance.protected : k => v }
  )
}
