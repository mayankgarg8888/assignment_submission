output "instance_ids" {
  value = {
    for name, inst in local.all_instances : name => inst.id
  }
}

output "private_ips" {
  value = {
    for name, inst in local.all_instances : name => inst.private_ip
  }
}

output "instance_summary" {
  value = {
    for name, inst in local.all_instances : name => {
      id         = inst.id
      private_ip = inst.private_ip
      public_ip  = inst.public_ip
      tags       = inst.tags
    }
  }
}
