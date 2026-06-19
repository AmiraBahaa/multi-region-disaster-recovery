resource "aws_db_subnet_group" "primary" {
  provider   = aws.primary
  name       = "${var.project_name}-primary"
  subnet_ids = aws_subnet.primary_private[*].id
}

resource "aws_db_subnet_group" "secondary" {
  provider   = aws.secondary
  name       = "${var.project_name}-secondary"
  subnet_ids = aws_subnet.secondary_private[*].id
}

resource "aws_security_group" "aurora_primary" {
  provider    = aws.primary
  name        = "${var.project_name}-aurora-primary"
  description = "Aurora access from app tier"
  vpc_id      = aws_vpc.primary.id

  ingress {
    from_port       = 5432
    to_port         = 5432
    protocol        = "tcp"
    security_groups = [aws_security_group.app_primary.id]
  }
}

resource "aws_security_group" "aurora_secondary" {
  provider    = aws.secondary
  name        = "${var.project_name}-aurora-secondary"
  description = "Aurora access from app tier"
  vpc_id      = aws_vpc.secondary.id

  ingress {
    from_port       = 5432
    to_port         = 5432
    protocol        = "tcp"
    security_groups = [aws_security_group.app_secondary.id]
  }
}

resource "aws_rds_global_cluster" "main" {
  provider                  = aws.primary
  global_cluster_identifier = "${var.project_name}-global"
  engine                    = "aurora-postgresql"
  engine_version            = "15.4"
  database_name             = var.db_name
  deletion_protection       = false
}

resource "aws_rds_cluster" "primary" {
  provider                    = aws.primary
  cluster_identifier          = "${var.project_name}-primary"
  engine                      = "aurora-postgresql"
  engine_version              = "15.4"
  global_cluster_identifier   = aws_rds_global_cluster.main.id
  master_username             = var.db_username
  manage_master_user_password = true
  db_subnet_group_name        = aws_db_subnet_group.primary.name
  vpc_security_group_ids      = [aws_security_group.aurora_primary.id]
  skip_final_snapshot         = true
  storage_encrypted           = true
  deletion_protection         = false
}

resource "aws_rds_cluster_instance" "primary" {
  count                = 2
  provider             = aws.primary
  identifier           = "${var.project_name}-primary-${count.index + 1}"
  cluster_identifier   = aws_rds_cluster.primary.id
  instance_class       = "db.r6g.large"
  engine               = aws_rds_cluster.primary.engine
  engine_version       = aws_rds_cluster.primary.engine_version
  db_subnet_group_name = aws_db_subnet_group.primary.name
}

resource "aws_rds_cluster" "secondary" {
  provider                  = aws.secondary
  cluster_identifier        = "${var.project_name}-secondary"
  engine                    = "aurora-postgresql"
  engine_version            = "15.4"
  global_cluster_identifier = aws_rds_global_cluster.main.id
  db_subnet_group_name      = aws_db_subnet_group.secondary.name
  vpc_security_group_ids    = [aws_security_group.aurora_secondary.id]
  skip_final_snapshot       = true
  storage_encrypted         = true

  depends_on = [aws_rds_cluster_instance.primary]
}

resource "aws_rds_cluster_instance" "secondary" {
  count                = 1
  provider             = aws.secondary
  identifier           = "${var.project_name}-secondary-${count.index + 1}"
  cluster_identifier   = aws_rds_cluster.secondary.id
  instance_class       = "db.r6g.large"
  engine               = aws_rds_cluster.secondary.engine
  engine_version       = aws_rds_cluster.secondary.engine_version
  db_subnet_group_name = aws_db_subnet_group.secondary.name
}
