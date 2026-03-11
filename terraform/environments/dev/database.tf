# ─── DB SUBNET GROUP ───────────────────────────────────
# Tells RDS which subnets it can launch into
resource "aws_db_subnet_group" "main" {
    name        = "${var.project_name}-db-subnet-group"
    subnet_ids  = aws_subnet.private[*].id
    description = "subnet group for RDS - private subnets only"

    tags = {
        Name       = "${var.project_name}-db-subnet-group"
        ManagedBy  = "terraform"
    }
}

# ─── RDS PARAMETER GROUP ───────────────────────────────
# Custom MySQL settings for performance tuning
resource "aws_db_parameter_group" "main" {
  name          = "${var.project_name}-db-params"
  family        = "mysql8.0"
  description = "Custom parameter group for Mysql 8.0"

  parameter {
    name    = "slow_query_log"
    value   = "1"
  } 

  parameter {
    name    = "long_query_time"
    value   = "2"
  }

  parameter {
    name    = "general_log"
    value    = "0"
  }

  tags = {
    Name    = "${var.project_name}-db-params"
    ManagedBy = "terraform"
  }
}

# ─── RDS INSTANCE ──────────────────────────────────────
resource "aws_db_instance" "main" {
  identifier = "${var.project_name}-mysql"

  # Engine
  engine               = "mysql"
  engine_version       = "8.0"
  instance_class       = var.db_instance_class

  # Storage
  allocated_storage     = var.db_allocated_storage
  max_allocated_storage = 100
  storage_type          = "gp3"
  storage_encrypted     = true

  # Credentials
  db_name  = var.db_name
  username = var.db_username
  password = var.db_password

  # Network
  db_subnet_group_name   = aws_db_subnet_group.main.name
  vpc_security_group_ids = [aws_security_group.rds.id]
  publicly_accessible    = false

  # High Availability
  multi_az = true

    # Configuration
  parameter_group_name = aws_db_parameter_group.main.name

  # Backups
  backup_retention_period = 7
  backup_window           = "03:00-04:00"
  maintenance_window      = "Mon:04:00-Mon:05:00"

  # Protection
  deletion_protection       = false
  skip_final_snapshot       = true
  delete_automated_backups  = true

  # Monitoring
  monitoring_interval = 60
  monitoring_role_arn = aws_iam_role.rds_monitoring.arn

  tags = {
    Name      = "${var.project_name}-mysql"
    ManagedBy = "terraform"
  }
}

# ─── RDS MONITORING ROLE ───────────────────────────────
resource "aws_iam_role" "rds_monitoring" {
  name = "${var.project_name}-rds-monitoring-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "monitoring.rds.amazonaws.com"
        }
      }
    ]
  })

  tags = {
    Name      = "${var.project_name}-rds-monitoring-role"
    ManagedBy = "terraform"
  }
}

resource "aws_iam_role_policy_attachment" "rds_monitoring" {
  role       = aws_iam_role.rds_monitoring.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonRDSEnhancedMonitoringRole"
}