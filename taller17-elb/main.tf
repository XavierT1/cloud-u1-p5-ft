provider "aws" {
  region = var.region
}

# ==========================================
# SECURITY GROUPS
# ==========================================

// Security Group para el EC2
resource "aws_security_group" "mi-sg-ec2" {
  name        = "mi-security-group-terraform-ec2-ft"
  description = "Security group para instancias EC2 - Xavier Tapia"
  vpc_id      = var.vpc_id
}

// Security Group para el ELB
resource "aws_security_group" "mi-sg-elb" {
  name        = "mi-security-group-terraform-elb-ft"
  description = "Security group para ELB - Xavier Tapia"
  vpc_id      = var.vpc_id
}

# ==========================================
# REGLAS DE ENTRADA Y SALIDA - ELB
# ==========================================

// Entrada HTTP (80) al ELB desde cualquier IP
resource "aws_vpc_security_group_ingress_rule" "elb_entrada_http" {
  security_group_id = aws_security_group.mi-sg-elb.id
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = 80
  to_port           = 80
  ip_protocol       = "tcp"
}

// Salida HTTP (80) del ELB hacia el Security Group de las EC2
resource "aws_vpc_security_group_egress_rule" "elb_salida_ec2" {
  security_group_id            = aws_security_group.mi-sg-elb.id
  referenced_security_group_id = aws_security_group.mi-sg-ec2.id
  from_port                    = 80
  to_port                      = 80
  ip_protocol                  = "tcp"
}

# ==========================================
# REGLAS DE ENTRADA Y SALIDA - EC2
# ==========================================

// Entrada HTTP (80) a las EC2 SOLO desde el Security Group del ELB
resource "aws_vpc_security_group_ingress_rule" "ec2_entrada_desde_elb" {
  security_group_id            = aws_security_group.mi-sg-ec2.id
  referenced_security_group_id = aws_security_group.mi-sg-elb.id
  from_port                    = 80
  to_port                      = 80
  ip_protocol                  = "tcp"
}

// Entrada SSH (22) para conectarse a las instancias
resource "aws_vpc_security_group_ingress_rule" "ec2_entrada_ssh" {
  security_group_id = aws_security_group.mi-sg-ec2.id
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = 22
  to_port           = 22
  ip_protocol       = "tcp"
}

// Salida de todo el tráfico hacia internet
resource "aws_vpc_security_group_egress_rule" "ec2_salida_internet" {
  security_group_id = aws_security_group.mi-sg-ec2.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
}

# ==========================================
# INSTANCIAS EC2 (3 INSTANCIAS)
# ==========================================

resource "aws_instance" "mi_instancia_elb" {
  ami                    = var.ami_id
  instance_type          = var.tipo_instancia
  key_name               = var.nombre_llave
  vpc_security_group_ids = [aws_security_group.mi-sg-ec2.id]
  count                  = var.cantidad_instancias

  tags = {
    Name = "Mi Instancia ELB FT - ${count.index + 1}"
  }
}