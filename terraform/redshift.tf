variable "redshift_password" {
  type      = string
  sensitive = true
}

variable "my_ip" {
  type = string # Tu IP pública, sin /32
}

# Grupo de seguridad: solo tu IP puede conectarse
resource "aws_security_group" "redshift_sg" {
  name        = "redshift-sg-et02_pi_terraform"
  description = "Permitir acceso al cluster de Redshift"

  ingress {
    from_port   = 5439
    to_port     = 5439
    protocol    = "tcp"
    cidr_blocks = ["${var.my_ip}/32"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name        = "redshift-sg-et02_pi_terraform"
    Environment = var.environment
  }
}

# Rol para que Redshift lea de S3
resource "aws_iam_role" "redshift_role" {
  name = "redshift-s3-role-et02_pi_terraform"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action    = "sts:AssumeRole"
      Effect    = "Allow"
      Principal = { Service = ["redshift.amazonaws.com", "redshift-serverless.amazonaws.com"] }
    }]
  })
}

resource "aws_iam_role_policy_attachment" "redshift_s3_read" {
  role       = aws_iam_role.redshift_role.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonS3ReadOnlyAccess"
}

# Namespace: base de datos y credenciales
resource "aws_redshiftserverless_namespace" "dw" {
  namespace_name      = "sem11-pi-tf"
  db_name             = "devdwpiterraform"
  admin_username      = "awsuser"
  admin_user_password = var.redshift_password
  iam_roles           = [aws_iam_role.redshift_role.arn]
}

# Workgroup: cómputo y red
resource "aws_redshiftserverless_workgroup" "dw" {
  namespace_name      = aws_redshiftserverless_namespace.dw.namespace_name
  workgroup_name      = "sem11-pi-tf"
  base_capacity       = 4
  security_group_ids  = [aws_security_group.redshift_sg.id]
  publicly_accessible = true # Necesario para conectarte desde tu Airflow local
}

output "redshift_endpoint" {
  value = aws_redshiftserverless_workgroup.dw.endpoint[0].address
}


