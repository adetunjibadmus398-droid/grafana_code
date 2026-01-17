#------------------------------------------------------------------------------
# EFS for Worker Keys (persistent RSA keys)
#------------------------------------------------------------------------------

resource "aws_efs_file_system" "worker_keys" {
  creation_token = "${var.name_prefix}-worker-keys"
  encrypted      = true
  # Not specifying kms_key_id = uses AWS managed key (aws/elasticfilesystem)

  performance_mode = "generalPurpose"
  throughput_mode  = "bursting"

  tags = merge(var.tags, {
    Name = "${var.name_prefix}-worker-keys"
  })
}

resource "aws_efs_mount_target" "worker_keys" {
  for_each = toset(var.private_subnet_ids)

  file_system_id  = aws_efs_file_system.worker_keys.id
  subnet_id       = each.value
  security_groups = [var.security_group_id]
}

resource "aws_efs_access_point" "worker_keys" {
  file_system_id = aws_efs_file_system.worker_keys.id

  posix_user {
    gid = 1000
    uid = 1000
  }

  root_directory {
    path = "/worker_keys"
    creation_info {
      owner_gid   = 1000
      owner_uid   = 1000
      permissions = "755"
    }
  }

  tags = merge(var.tags, {
    Name = "${var.name_prefix}-worker-keys-ap"
  })
}
