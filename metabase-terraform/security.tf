# ---------------------------------------------------------------------------
# Security groups — traffic is only allowed along the chain:
#   internet -> ALB (80/443) -> Metabase (3000) -> PostgreSQL (5432)
# ---------------------------------------------------------------------------

resource "aws_security_group" "alb" {
  name        = "${local.name}-alb-sg"
  description = "Allow HTTP/HTTPS from the internet to the ALB"
  vpc_id      = aws_vpc.main.id

  ingress {
    description = "HTTP"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "HTTPS"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = { Name = "${local.name}-alb-sg" }
}

resource "aws_security_group" "metabase" {
  name        = "${local.name}-metabase-sg"
  description = "Allow traffic to Metabase only from the ALB"
  vpc_id      = aws_vpc.main.id

  ingress {
    description     = "Metabase from ALB only"
    from_port       = 3000
    to_port         = 3000
    protocol        = "tcp"
    security_groups = [aws_security_group.alb.id]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = { Name = "${local.name}-metabase-sg" }
}

resource "aws_security_group" "database" {
  name        = "${local.name}-db-sg"
  description = "Allow PostgreSQL only from Metabase tasks"
  vpc_id      = aws_vpc.main.id

  ingress {
    description     = "PostgreSQL from Metabase only"
    from_port       = 5432
    to_port         = 5432
    protocol        = "tcp"
    security_groups = [aws_security_group.metabase.id]
  }

  # No egress rules needed for RDS, but allow responses within the VPC.
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = [var.vpc_cidr]
  }

  tags = { Name = "${local.name}-db-sg" }
}
