variable "project_name" {
  description = "Project name, used as a prefix for resource names"
  type        = string
  default     = "metabase"
}

variable "environment" {
  description = "Environment name (dev, staging, prod)"
  type        = string
  default     = "dev"
}

variable "aws_region" {
  description = "AWS region to deploy into"
  type        = string
  default     = "ap-southeast-1"
}

variable "vpc_cidr" {
  description = "CIDR block for the VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "public_subnet_cidrs" {
  description = "CIDR blocks for public subnets (ALB, NAT gateway)"
  type        = list(string)
  default     = ["10.0.0.0/24", "10.0.1.0/24"]
}

variable "private_subnet_cidrs" {
  description = "CIDR blocks for private subnets (Metabase ECS tasks)"
  type        = list(string)
  default     = ["10.0.10.0/24", "10.0.11.0/24"]
}

variable "database_subnet_cidrs" {
  description = "CIDR blocks for isolated database subnets (RDS PostgreSQL)"
  type        = list(string)
  default     = ["10.0.20.0/24", "10.0.21.0/24"]
}

# ---------- Metabase ----------

variable "metabase_image" {
  description = "Metabase container image"
  type        = string
  default     = "metabase/metabase:v0.50.26"
}

variable "metabase_cpu" {
  description = "Fargate task CPU units (1024 = 1 vCPU)"
  type        = number
  default     = 1024
}

variable "metabase_memory" {
  description = "Fargate task memory in MiB"
  type        = number
  default     = 2048
}

variable "metabase_desired_count" {
  description = "Number of Metabase tasks to run"
  type        = number
  default     = 1
}

# ---------- Database ----------

variable "db_name" {
  description = "PostgreSQL database name for the Metabase application database"
  type        = string
  default     = "metabase"
}

variable "db_username" {
  description = "PostgreSQL master username"
  type        = string
  default     = "metabase"
}

variable "db_instance_class" {
  description = "RDS instance class"
  type        = string
  default     = "db.t4g.micro"
}

variable "db_allocated_storage" {
  description = "RDS allocated storage in GB"
  type        = number
  default     = 20
}

variable "db_engine_version" {
  description = "PostgreSQL engine version"
  type        = string
  default     = "16.4"
}

variable "db_multi_az" {
  description = "Enable Multi-AZ for RDS (recommended for prod)"
  type        = bool
  default     = false
}

variable "db_deletion_protection" {
  description = "Enable deletion protection on the RDS instance"
  type        = bool
  default     = false
}

# ---------- HTTPS (optional) ----------

variable "acm_certificate_arn" {
  description = "ARN of an ACM certificate for HTTPS on the ALB. Leave empty to serve HTTP only."
  type        = string
  default     = ""
}
