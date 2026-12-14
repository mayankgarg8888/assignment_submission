variable "instances" {

  type = map(object({
    instance_type = string 
    ami           = string 
    key_name = string
    root_volume_type = string
    root_volume_size = number
    root_volume_iops = optional(number, null)
    subnet_id              = optional(string, null)
    vpc_security_group_ids = optional(list(string), [])
    environment = string 
    owner       = string 
    prevent_destroy = optional(bool, false)
  }))

  validation {
    condition = alltrue([
      for k, v in var.instances :
      contains(["gp2", "gp3", "io1", "io2", "sc1", "st1"], v.root_volume_type)
    ])
    error_message = "root_volume_type must be one of: gp2, gp3, io1, io2, sc1, st1."
  }

  validation {
    condition = alltrue([
      for k, v in var.instances :
      v.root_volume_type != "io1" && v.root_volume_type != "io2"
      ? true
      : v.root_volume_iops != null && v.root_volume_iops >= 100
    ])
    error_message = "root_volume_iops must be set (>= 100) when root_volume_type is io1 or io2."
  }
}

variable "global_tags" {
  type        = map(string)
  default     = {}
}

variable "aws_region" {
  type        = string
  default     = "ap-south-1"
}
