#------------------------------------------------------------------------------
# Database Module - RDS PostgreSQL and ElastiCache Redis
#------------------------------------------------------------------------------

#------------------------------------------------------------------------------
# RDS Subnet Group
#------------------------------------------------------------------------------
resource "aws_db_subnet_group" "main" {
  name       = "${var.name_prefix}-db-subnet-group"
  subnet_ids = var.private_subnet_ids

  tags = merge(var.tags, {
    Name = "${var.name_prefix}-db-subnet-group"
  })
}

#------------------------------------------------------------------------------
# RDS PostgreSQL - Generate Password
#------------------------------------------------------------------------------
resource "random_password" "rds" {
  length           = 32
  special          = true
  override_special = "!#$%&*()-_=+[]{}<>:?"
}

#------------------------------------------------------------------------------
# RDS PostgreSQL Instance
#------------------------------------------------------------------------------
resource "aws_db_instance" "postgres" {
  identifier = "${var.name_prefix}-postgres"

  engine         = "postgres"
  engine_version = "15.4"
  instance_class = var.rds_instance_class

  allocated_storage     = var.rds_allocated_storage
  max_allocated_storage = var.rds_allocated_storage * 2
  storage_type          = "gp3"
  storage_encrypted     = true
  # Not specifying kms_key_id = uses AWS managed key (aws/rds)

  db_name  = var.rds_db_name
  username = var.rds_username
  password = random_password.rds.result

  db_subnet_group_name   = aws_db_subnet_group.main.name
  vpc_security_group_ids = [var.rds_security_group_id]

  multi_az               = false # Dev environment
  publicly_accessible    = false
  deletion_protection    = false # Dev environment
  skip_final_snapshot    = true  # Dev environment
  copy_tags_to_snapshot  = true

  backup_retention_period = 7
  backup_window           = "03:00-04:00"
  maintenance_window      = "Mon:04:00-Mon:05:00"

  performance_insights_enabled = false # Not available on db.t3.micro

  tags = merge(var.tags, {
    Name = "${var.name_prefix}-postgres"
  })
}

#------------------------------------------------------------------------------
# ElastiCache Subnet Group
#------------------------------------------------------------------------------
resource "aws_elasticache_subnet_group" "main" {
  name       = "${var.name_prefix}-redis-subnet-group"
  subnet_ids = var.private_subnet_ids

  tags = merge(var.tags, {
    Name = "${var.name_prefix}-redis-subnet-group"
  })
}

#------------------------------------------------------------------------------
# ElastiCache Redis Cluster
#------------------------------------------------------------------------------
resource "aws_elasticache_cluster" "redis" {
  cluster_id           = "${var.name_prefix}-redis"
  engine               = "redis"
  engine_version       = "7.0"
  node_type            = var.redis_node_type
  num_cache_nodes      = 1
  parameter_group_name = "default.redis7"
  port                 = 6379

  subnet_group_name  = aws_elasticache_subnet_group.main.name
  security_group_ids = [var.redis_security_group_id]

  # Note: t3.micro doesn't support encryption at rest
  # TLS in-transit is available
  transit_encryption_enabled = false # Disable for simplicity in dev

  snapshot_retention_limit = 0 # Dev environment - no snapshots
  maintenance_window       = "mon:05:00-mon:06:00"

  tags = merge(var.tags, {
    Name = "${var.name_prefix}-redis"
  })
}
