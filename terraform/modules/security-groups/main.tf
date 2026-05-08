resource "aws_security_group" "jenkins" {
  name        = "${var.environment}-jenkins-sg"
  description = "Security group for Jenkins CI/CD server"
  vpc_id      = var.vpc_id

  # Jenkins UI — restrict to known IPs only (never 0.0.0.0/0)
  dynamic "ingress" {
    for_each = var.allowed_cidr_blocks
    content {
      from_port   = 8080
      to_port     = 8080
      protocol    = "tcp"
      cidr_blocks = [ingress.value]
      description = "Jenkins UI access"
    }
  }

  # SSH — restricted ingress only
  dynamic "ingress" {
    for_each = var.allowed_cidr_blocks
    content {
      from_port   = 22
      to_port     = 22
      protocol    = "tcp"
      cidr_blocks = [ingress.value]
      description = "SSH access"
    }
  }

  egress {
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
    description = "HTTPS outbound for package downloads"
  }

  egress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
    description = "HTTP outbound"
  }

  tags = {
    Name        = "${var.environment}-jenkins-sg"
    Environment = var.environment
    ManagedBy   = "terraform"
  }
}
