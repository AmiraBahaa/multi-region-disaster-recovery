output "primary_alb_dns" {
  value = aws_lb.primary.dns_name
}

output "secondary_alb_dns" {
  value = aws_lb.secondary.dns_name
}

output "app_endpoint" {
  value = "${var.app_subdomain}.${var.domain_name}"
}

output "aurora_global_cluster_id" {
  value = aws_rds_global_cluster.main.id
}

output "aurora_primary_endpoint" {
  value     = aws_rds_cluster.primary.endpoint
  sensitive = true
}

output "aurora_secondary_reader_endpoint" {
  value     = aws_rds_cluster.secondary.reader_endpoint
  sensitive = true
}

output "s3_primary_bucket" {
  value = aws_s3_bucket.primary.bucket
}

output "s3_secondary_bucket" {
  value = aws_s3_bucket.secondary.bucket
}

output "dynamodb_global_table" {
  value = aws_dynamodb_table.sessions.name
}
