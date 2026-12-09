provider "aws" {
  region = var.region
}

//Crear el security group EC2
resource "aws_security_group" "mi-sg-ec2" {
  name        = "mi-security-group-terraform-ec2-ft-v2"             #nombre del security group
  description = "Security group para instancias EC2 - Xavier Tapia" #descripcion del security group
  vpc_id      = "vpc-0c2502819cb5330b9"                             #ID del VPC donde se creara el security group
}

//Crear el security group ELB
resource "aws_security_group" "mi-sg-elb" {
  name        = "mi-security-group-terraform-elb-ft-v2"  #nombre del security group
  description = "Security group para ELB - Xavier Tapia" #descripcion del security group
  vpc_id      = "vpc-0c2502819cb5330b9"                  #ID del VPC donde se creara el security group
}


//reglas entrada SG EC2
// regla de entrada HTTP
resource "aws_vpc_security_group_ingress_rule" "http_ingress_ec2" {
  security_group_id            = aws_security_group.mi-sg-ec2.id
  referenced_security_group_id = aws_security_group.mi-sg-elb.id
  ip_protocol                  = "tcp"
  from_port                    = 80
  to_port                      = 80
}

// regla de entrada SSH opcional
resource "aws_vpc_security_group_ingress_rule" "ssh_ingress_ec2" {
  security_group_id = aws_security_group.mi-sg-ec2.id
  ip_protocol       = "tcp"
  from_port         = 22
  to_port           = 22
  cidr_ipv4         = "0.0.0.0/0"
}

//reglas salida SG EC2
//regla a internet
resource "aws_vpc_security_group_egress_rule" "internet_egress_ec2" {
  security_group_id = aws_security_group.mi-sg-ec2.id
  ip_protocol       = "-1"
  cidr_ipv4         = "0.0.0.0/0"
}

//reglas entrada SG ELB
//regla de entrada HTTP
resource "aws_vpc_security_group_ingress_rule" "http_ingress_elb" {
  security_group_id = aws_security_group.mi-sg-elb.id
  ip_protocol       = "tcp"
  from_port         = 80
  to_port           = 80
  cidr_ipv4         = "0.0.0.0/0"
}

//reglas salida SG ELB
//regla de salida HTTP hacia el SG EC2
resource "aws_vpc_security_group_egress_rule" "http_egress_elb" {
  security_group_id            = aws_security_group.mi-sg-elb.id
  referenced_security_group_id = aws_security_group.mi-sg-ec2.id
  ip_protocol                  = "tcp"
  from_port                    = 80
  to_port                      = 80
}


//Crear las instancias EC2 (3 instancias)
resource "aws_instance" "mi-instancia-ec2" {
  count                  = 3                                 #cantidad de instancias
  ami                    = "ami-03131b864b200af53"           #AMI de Amazon Linux
  instance_type          = "t2.micro"                        #tipo de instancia
  key_name               = "mi-primera-llaves-ft"            #nombre de la llave creada
  vpc_security_group_ids = [aws_security_group.mi-sg-ec2.id] #asignar el security group EC2
  user_data              = <<-EOF
#!/bin/bash

dnf update -y
dnf install -y httpd
systemctl enable --now httpd

# Declarar las variables
IP=$(hostname -I)
USUARIO=$(whoami)
HOSTNAME=$(hostname)
FECHA=$(date)

# Pagina HTML
cat > /var/www/html/index.html <<HTML
<!DOCTYPE html>
<html lang="es">
<head>
<meta charset="UTF-8">
<title>Mi primera instancia EC2</title>
</head>
<body>
<h1>Bienvenidos a AWS</h1>
<h1>IP: $IP</h1>
<h1>Usuario: $USUARIO</h1>
<h1>Hostname: $HOSTNAME</h1>
<h1>Fecha: $FECHA</h1>
</body>
</html>
HTML
EOF

  tags = {
    Name = "mi-instancia-ec2-${count.index + 1}" #nombre de la instancia
  }
}


//Crear el ALB
resource "aws_lb" "mi-alb" {
  name = "mi-alb-terraform"
  //false: balanceador publico, true: balanceador privado o interno
  internal           = false
  load_balancer_type = "application"
  ip_address_type    = "ipv4"
  security_groups    = [aws_security_group.mi-sg-elb.id] #asignar el security group ELB
  subnets = [                                            #subnets publicas del VPC
    "subnet-0e3a50936e64f042d",
    "subnet-07c64a640710dec06",
    "subnet-08cf134f00a2fe20c",
    "subnet-0989692bac7dc24aa",
    "subnet-0777b11c08c221535",
    "subnet-022f70ff1ae190623"
  ]

  tags = {
    Name = "mi-alb-terraform" #nombre del balanceador
  }
}


//Crear el Target Group
resource "aws_lb_target_group" "mi-target-group" {
  name             = "mi-target-group-terraform"
  port             = 80 //Puerto con el que se comunica con las instancias
  protocol         = "HTTP"
  protocol_version = "HTTP1"
  target_type      = "instance" //tipo de target, puede ser instance, ip o lambda
  //vpc donde se encuentran las instancias EC2
  vpc_id                        = "vpc-0c2502819cb5330b9"
  load_balancing_algorithm_type = "round_robin" //algoritmo de balanceo de carga

  //health check
  health_check {
    //habilitar health check
    enabled = true
    //protocolo de health check
    protocol = "HTTP"
    port     = 80
    path     = "/"
    interval = 30
    timeout  = 5 //tiempo maximo de espera

    healthy_threshold   = 2 //numero de respuestas exitosas para considerar la instancia saludable (minimo 2)
    unhealthy_threshold = 2 //numero de respuestas fallidas para considerar la instancia no saludable (minimo 2)

    matcher = "200" //codigo que espero que me responda para declararlo como valido
  }

  tags = {
    Name = "mi-target-group-terraform" #nombre del target group
  }
}

//Asociar las instancias EC2 al target group
resource "aws_lb_target_group_attachment" "mi-target-group-attachment" {
  count = 3
  //identificador arn del target group al que se asociaran las instancias EC2
  target_group_arn = aws_lb_target_group.mi-target-group.arn

  //identificador de las instancias EC2 que se asociaran al target group
  target_id = aws_instance.mi-instancia-ec2[count.index].id

  //el puerto en donde estan escuchando las instancias, debe ser el mismo que el del target group
  port = 80
}

//Creacion del listener del ALB
//donde va a estar escuchando el balanceador
resource "aws_lb_listener" "mi-listener" {
  //identificador ARN del ALB al que se asociara el listener
  load_balancer_arn = aws_lb.mi-alb.arn
  //puerto donde esta escuchando el listener
  port     = 80
  protocol = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.mi-target-group.arn
  }
}

