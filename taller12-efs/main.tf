# Configuracion del proveedor de AWS
provider "aws" {
  region = var.region
}

# Obtener las subredes de la VPC para crear los Mount Targets del EFS
data "aws_subnets" "vpc_subnets" {
  filter {
    name   = "vpc-id"
    values = [var.vpc_id]
  }
}

data "aws_subnet" "detalles_subnets" {
  for_each = toset(data.aws_subnets.vpc_subnets.ids)
  id       = each.value
}

locals {
  # Un solo subnet_id por Zona de Disponibilidad (AWS EFS permite 1 Mount Target por AZ)
  subnets_por_az = {
    for az, ids in {
      for s in data.aws_subnet.detalles_subnets : s.availability_zone => s.id...
    } : az => ids[0]
  }
}

# Security Group para las instancias EC2
resource "aws_security_group" "mi-sg-efs-instancias-14" {
  name        = "mi-security-group-terraform-efs-intancias"
  description = "Security group para mis instancias EC2 con EFS"
  vpc_id      = var.vpc_id
}

# Security Group para EFS
resource "aws_security_group" "mi-sg-efs" {
  name        = "mi-security-group-terraform-efs"
  description = "Security group para el sistema de archivos EFS"
  vpc_id      = var.vpc_id
}

# --- Reglas SG Instancias ---

# Entrada SSH (puerto 22)
resource "aws_vpc_security_group_ingress_rule" "entrada_ssh_instancias" {
  security_group_id = aws_security_group.mi-sg-efs-instancias-14.id
  ip_protocol       = "tcp"
  from_port         = 22
  to_port           = 22
  cidr_ipv4         = "0.0.0.0/0"
}

# Salida hacia EFS (puerto 2049 NFS)
resource "aws_vpc_security_group_egress_rule" "salida_efs" {
  security_group_id            = aws_security_group.mi-sg-efs-instancias-14.id
  ip_protocol                  = "tcp"
  from_port                    = 2049
  to_port                      = 2049
  referenced_security_group_id = aws_security_group.mi-sg-efs.id
}

# Salida a Internet (todo el trafico para instalar paquetes)
resource "aws_vpc_security_group_egress_rule" "salida_internet" {
  security_group_id = aws_security_group.mi-sg-efs-instancias-14.id
  ip_protocol       = "-1"
  cidr_ipv4         = "0.0.0.0/0"
}

# --- Reglas SG EFS ---

# Entrada desde las instancias EC2 por el puerto 2049 (NFS)
resource "aws_vpc_security_group_ingress_rule" "entrada_efs" {
  security_group_id            = aws_security_group.mi-sg-efs.id
  ip_protocol                  = "tcp"
  from_port                    = 2049
  to_port                      = 2049
  referenced_security_group_id = aws_security_group.mi-sg-efs-instancias-14.id
}

# --- Amazon EFS ---

# Sistema de archivos EFS
resource "aws_efs_file_system" "mi_efs" {
  creation_token = "mi-efs-taller12"
  encrypted      = true

  tags = {
    Name = "Mi-EFS-Terraform"
  }
}

# Mount Targets en cada Zona de Disponibilidad de la VPC
resource "aws_efs_mount_target" "efs_mount_targets" {
  for_each        = local.subnets_por_az
  file_system_id  = aws_efs_file_system.mi_efs.id
  subnet_id       = each.value
  security_groups = [aws_security_group.mi-sg-efs.id]
}

# --- Instancias EC2 ---

resource "aws_instance" "mi_instancia_efs" {
  count                  = var.cantidad_instancias
  ami                    = var.ami_id
  instance_type          = var.tipo_instancia
  key_name               = var.nombre_llave
  vpc_security_group_ids = [aws_security_group.mi-sg-efs-instancias-14.id]

  # El EFS se monta MANUALMENTE por SSH (ver comandos en el output "comandos_montaje_efs")

  tags = {
    Name = "Mi instancia EFS-${count.index + 1}"
  }
}
