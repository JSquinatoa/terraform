# Configuracion básica de terraform
terraform {
  required_version = ">= 1.8.0"
  required_providers {
    aws = {
        source  = "hashicorp/aws"
        version = "~> 6.0"
    }
  }  
}

# Configuracion del Provider
provider "aws"{    
    # region
    region = "us-east-1"
}

# esto es apra que use la vcp por defecto
data "aws_vpc" "default" {
    default = true  
}

# Creacion de grupo de seguridad reglas de entrada SSH y HTTP
resource "aws_security_group" "web_sg" {
    name        = "terraform-web-sg"  
    description = "SG para SSH y HTTP"
    vpc_id      = data.aws_vpc.default.id
}

# este es el nombre que yo declaro para trabajar en mi main
resource "aws_vpc_security_group_ingress_rule" "ssh" {
    security_group_id = aws_security_group.web_sg.id
    description       = "Entrada SSH"
    from_port         = 22
    to_port           = 22
    ip_protocol       = "tcp"
    cidr_ipv4         = "0.0.0.0/0"
}

resource "aws_vpc_security_group_ingress_rule" "http" {
    security_group_id = aws_security_group.web_sg.id
    description       = "Entrada HTTP"
    from_port         = 80
    to_port           = 80
    ip_protocol       = "tcp"
    cidr_ipv4         = "0.0.0.0/0"
}

# Agregamos una regla de salida a internet
resource "aws_vpc_security_group_egress_rule" "Internet" {
    security_group_id = aws_security_group.web_sg.id
    description       = "Salida a Internet"
    ip_protocol       = "-1"
    cidr_ipv4         = "0.0.0.0/0"  
}

# Configuracion de la instancia ec2
resource "aws_instance" "servidor_web" {
    # declarar variables que necestmoas 
    ami           = "ami-01edba92f9036f76e"
    instance_type = "t3.small"

    tags = {
      Name = "Mi Servidor Web 2 SG"
    }

    # par claves
    key_name = "pc-terraform"

    # esto asocia una ip public a mi isntancia ec2 
    associate_public_ip_address = true

    # asociar a un security group
    vpc_security_group_ids = [
        aws_security_group.web_sg.id
    ]
}

# impresion de salidas Outputs / opcional pero buena practica 
output "instancia_id" {
    value = aws_instance.servidor_web.id  
}

output "ip_publica" {
    value = aws_instance.servidor_web.public_ip  
}

resource "aws_s3_bucket" "mi_bucket" {
  bucket = "bucket-s3-terraform-jsq" 

  tags = {
    Ambiente = "Desarrollo"
  }
}

########################
# Crear el grupo de seguridad para la base de datos (Permite tráfico al puerto 5432)
resource "aws_security_group" "rds_sg" {
  name        = "rds-postgres-sg"
  description = "Grupo de seguridad para RDS Postgres"
  vpc_id      = data.aws_vpc.default.id

  ingress {
    description = "Acceso a Postgres"
    from_port   = 5432
    to_port     = 5432
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"] 
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

# Configuración de la instancia RDS Postgres
resource "aws_db_instance" "postgres_instance" {
  identifier             = "mi-base-datos-postgres"
  engine                 = "postgres"
  engine_version         = "16" # <-- Cambia esto, quita el .3
  instance_class         = "db.t3.micro"
  allocated_storage      = 10
  db_name                = "midatabase"
  username               = "adminpostgres"
  password               = "PasswordSeguro123" 
  skip_final_snapshot    = true
  publicly_accessible    = false
  vpc_security_group_ids = [aws_security_group.rds_sg.id] 
}
 
# Output para obtener el endpoint de conexión
output "rds_endpoint" {
  description = "Dirección de conexión a la base de datos"
  value       = aws_db_instance.postgres_instance.endpoint # Corregido el nombre a postgres_instance
}