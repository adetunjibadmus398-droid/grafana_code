#------------------------------------------------------------------------------
# Compute Module - ECS Cluster with EC2 Spot Instances
#------------------------------------------------------------------------------

#------------------------------------------------------------------------------
# ECS Cluster
#------------------------------------------------------------------------------
resource "aws_ecs_cluster" "main" {
  name = var.name_prefix

  setting {
    name  = "containerInsights"
    value = "disabled" # Save costs in dev
  }

  tags = merge(var.tags, {
    Name = var.name_prefix
  })
}

#------------------------------------------------------------------------------
# Launch Template for EC2 Spot Instances
#------------------------------------------------------------------------------
resource "aws_launch_template" "ecs" {
  name_prefix   = "${var.name_prefix}-ecs-"
  image_id      = var.ecs_ami_id
  instance_type = var.ecs_instance_type

  iam_instance_profile {
    name = var.ecs_instance_profile_name
  }

  network_interfaces {
    associate_public_ip_address = false
    security_groups             = [var.ecs_security_group_id]
  }

  block_device_mappings {
    device_name = "/dev/xvda"

    ebs {
      volume_size           = var.ecs_root_volume_size
      volume_type           = "gp3"
      encrypted             = true
      delete_on_termination = true
      # Not specifying kms_key_id = uses AWS managed key (aws/ebs)
    }
  }

  user_data = base64encode(<<-EOF
    #!/bin/bash
    # Configure ECS agent
    cat <<'EOSCONF' >> /etc/ecs/ecs.config
    ECS_CLUSTER=${var.name_prefix}
    ECS_ENABLE_CONTAINER_METADATA=true
    ECS_ENABLE_SPOT_INSTANCE_DRAINING=true
    ECS_CONTAINER_STOP_TIMEOUT=30s
    ECS_ENGINE_TASK_CLEANUP_WAIT_DURATION=1h
    EOSCONF

    # Install SSM agent (for debugging)
    yum install -y amazon-ssm-agent
    systemctl enable amazon-ssm-agent
    systemctl start amazon-ssm-agent
  EOF
  )

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required" # IMDSv2
    http_put_response_hop_limit = 2
  }

  monitoring {
    enabled = false # Save costs in dev
  }

  tag_specifications {
    resource_type = "instance"
    tags = merge(var.tags, {
      Name = "${var.name_prefix}-ecs-instance"
    })
  }

  tag_specifications {
    resource_type = "volume"
    tags = merge(var.tags, {
      Name = "${var.name_prefix}-ecs-volume"
    })
  }

  tags = merge(var.tags, {
    Name = "${var.name_prefix}-ecs-lt"
  })

  lifecycle {
    create_before_destroy = true
  }
}

#------------------------------------------------------------------------------
# Auto Scaling Group with Spot Instances
#------------------------------------------------------------------------------
resource "aws_autoscaling_group" "ecs" {
  name                = "${var.name_prefix}-ecs-asg"
  vpc_zone_identifier = var.private_subnet_ids
  min_size            = 1
  max_size            = 1
  desired_capacity    = 1

  # Protect from scale-in during deployments
  protect_from_scale_in = true

  mixed_instances_policy {
    instances_distribution {
      on_demand_base_capacity                  = 0
      on_demand_percentage_above_base_capacity = 0
      spot_allocation_strategy                 = "capacity-optimized"
    }

    launch_template {
      launch_template_specification {
        launch_template_id = aws_launch_template.ecs.id
        version            = "$Latest"
      }

      override {
        instance_type     = var.ecs_instance_type
        weighted_capacity = "1"
      }

      override {
        instance_type     = var.ecs_instance_type_fallback
        weighted_capacity = "1"
      }
    }
  }

  tag {
    key                 = "Name"
    value               = "${var.name_prefix}-ecs-instance"
    propagate_at_launch = true
  }

  tag {
    key                 = "AmazonECSManaged"
    value               = "true"
    propagate_at_launch = true
  }

  dynamic "tag" {
    for_each = var.tags
    content {
      key                 = tag.key
      value               = tag.value
      propagate_at_launch = true
    }
  }

  lifecycle {
    ignore_changes = [desired_capacity]
  }
}

#------------------------------------------------------------------------------
# ECS Capacity Provider
#------------------------------------------------------------------------------
resource "aws_ecs_capacity_provider" "main" {
  name = "${var.name_prefix}-cp"

  auto_scaling_group_provider {
    auto_scaling_group_arn         = aws_autoscaling_group.ecs.arn
    managed_termination_protection = "ENABLED"

    managed_scaling {
      maximum_scaling_step_size = 1
      minimum_scaling_step_size = 1
      status                    = "ENABLED"
      target_capacity           = 100
    }
  }

  tags = var.tags
}

resource "aws_ecs_cluster_capacity_providers" "main" {
  cluster_name = aws_ecs_cluster.main.name

  capacity_providers = [aws_ecs_capacity_provider.main.name]

  default_capacity_provider_strategy {
    base              = 1
    weight            = 100
    capacity_provider = aws_ecs_capacity_provider.main.name
  }
}

#------------------------------------------------------------------------------
# Cloud Map Namespace for Service Discovery
#------------------------------------------------------------------------------
resource "aws_service_discovery_private_dns_namespace" "main" {
  name        = "valkra.local"
  description = "Private DNS namespace for Valkra services"
  vpc         = var.vpc_id

  tags = merge(var.tags, {
    Name = "${var.name_prefix}-namespace"
  })
}
