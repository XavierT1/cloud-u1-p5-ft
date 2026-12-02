output "efs_id" {
  description = "ID del sistema de archivos EFS creado"
  value       = aws_efs_file_system.mi_efs.id
}

output "efs_dns_name" {
  description = "Nombre DNS del sistema de archivos EFS"
  value       = aws_efs_file_system.mi_efs.dns_name
}

output "ids_instancias" {
  description = "IDs de las instancias EC2 creadas"
  value       = aws_instance.mi_instancia_efs[*].id
}

output "ip_publica_instancias" {
  description = "IPs publicas de las instancias EC2 creadas"
  value       = aws_instance.mi_instancia_efs[*].public_ip
}

output "zonas_disponibilidad" {
  description = "Zonas de disponibilidad de las instancias EC2 creadas"
  value       = aws_instance.mi_instancia_efs[*].availability_zone
}

output "comandos_ssh" {
  description = "Comandos SSH para conectarse a las instancias"
  value       = [for ip in aws_instance.mi_instancia_efs[*].public_ip : "ssh -i ${var.nombre_llave}.pem ec2-user@${ip}"]
}

output "comandos_montaje_efs" {
  description = "Comandos para montar manualmente el EFS dentro de cada instancia"
  value = [
    "sudo yum install -y amazon-efs-utils",
    "sudo mkdir -p /mnt/efs",
    "sudo mount -t efs -o tls ${aws_efs_file_system.mi_efs.id}:/ /mnt/efs",
    "df -h /mnt/efs",
  ]
}
