variable "region" {
  description = "Región de AWS"
  type        = string
  default     = "us-east-1"
}

variable "vpc_id" {
  description = "ID de la VPC"
  type        = string
  default     = "vpc-0c2502819cb5330b9"
}

variable "ami_id" {
  description = "ID de la AMI"
  type        = string
  default     = "ami-0c230065b91270bc6"
}

variable "tipo_instancia" {
  description = "Tipo de la instancia"
  type        = string
  default     = "t3.micro"
}

variable "nombre_llave" {
  description = "Nombre de la llave SSH"
  type        = string
  default     = "mi-primera-llaves-ft"
}

variable "cantidad_instancias" {
  description = "Cantidad de instancias"
  type        = number
  default     = 3
}