output "metabase_url" {
  description = "URL to access Metabase"
  value       = var.acm_certificate_arn != "" ? "https://${aws_lb.main.dns_name}" : "http://${aws_lb.main.dns_name}"
}

output "alb_dns_name" {
  description = "DNS name of the load balancer (point your CNAME here)"
  value       = aws_lb.main.dns_name
}

output "rds_endpoint" {
  description = "RDS PostgreSQL endpoint (only reachable from inside the VPC)"
  value       = aws_db_instance.metabase.address
}

output "db_secret_arn" {
  description = "Secrets Manager ARN holding the database credentials"
  value       = aws_secretsmanager_secret.db.arn
}

output "ecs_cluster_name" {
  description = "ECS cluster name"
  value       = aws_ecs_cluster.main.name
}
