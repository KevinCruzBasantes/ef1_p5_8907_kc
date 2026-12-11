provider "aws" {
  region = "us-east-1"
}

//SG para instancias
resource "aws_security_group" "ec2-instancias-sg" {
  name = "grupo-seguridad-instancias-ec2"
  description = "Grupo de seguridad para las instancias"
    vpc_id = "vpc-0e8eef941e0d368ae"
}
//SG para el balanceador
resource "aws_security_group" "elb-grupo-seguridad" {
  name = "grupo-seguridad-elb"
  description = "Grupo de seguridad para el ELB"
  vpc_id = "vpc-0e8eef941e0d368ae"
}

//Reglas de entrada para SG de EC2
resource "aws_vpc_security_group_ingress_rule" "ec2-entrada-http" {
  security_group_id = aws_security_group.ec2-instancias-sg.id
  ip_protocol = "tcp"
  from_port = 80
  to_port = 80
  cidr_ipv4 = "0.0.0.0/0"
}
resource "aws_vpc_security_group_ingress_rule" "ec2-entrada-ssh" {
  security_group_id = aws_security_group.ec2-instancias-sg.id
  ip_protocol = "tcp"
  from_port = 22
  to_port = 22
  cidr_ipv4 = "0.0.0.0/0"
}
//Regla de salida para SG de EC2
resource "aws_vpc_security_group_egress_rule" "ec2-salida-http" {
  security_group_id = aws_security_group.ec2-instancias-sg.id
  referenced_security_group_id = aws_security_group.ec2-instancias-sg.id
  ip_protocol = "-1"
  cidr_ipv4 = "0.0.0.0/0"
}

//Reglas de entrada de ELB
resource "aws_vpc_security_group_ingress_rule" "elb-entrada-internet" {
  security_group_id = aws_security_group.elb-grupo-seguridad.id
  ip_protocol = "tcp"
  to_port = 80
  from_port = 80
  cidr_ipv4 = "0.0.0.0/0"
}

//regla de salida ELB
resource "aws_vpc_security_group_egress_rule" "elb_salida_ec2" {
  security_group_id            = aws_security_group.elb-grupo-seguridad.id
  referenced_security_group_id = aws_security_group.elb-grupo-seguridad.id
  ip_protocol                  = "tcp"
  from_port                    = 80
  to_port                      = 80
}
//
resource "aws_instance" "mi_instancia_ec2" {
  count                  = 3
  ami                    = "ami-00be561c77abfcb70"
  instance_type          = "t2.micro"
  key_name               = "mi-clave"
  vpc_security_group_ids = aws_security_group.ec2-instancias-sg.id
  user_data              = ""

  tags = {
    Name = "instancia-sumativa"
  }
}

resource "aws_lb" "mi_alb" {
  name               = "alb-sumativa"
  internal           = false
  load_balancer_type = "application"
  ip_address_type    = "ipv4"
  security_groups    = [aws_security_group.elb-grupo-seguridad.id]
  subnets            = ["subnet-029c79591a134f916",
  "subnet-0bf3662f807618907",
  "subnet-052ac8cf87f05e537",
  "subnet-094d5b2a02a0dd879",
  "subnet-04749929d6fe4a69f",
  "subnet-024890260fa4bba1d"]

  tags = {
    Name = "alb-balanceador-sumativa"
  }
}


resource "aws_lb_target_group" "target_group-sumativa" {
  name                          = "target-group-alb"
  port                          = 80
  protocol                      = "HTTP"
  protocol_version              = "HTTP1"
  target_type                   = "alb"
  vpc_id                        = "vpc-0e8eef941e0d368ae"


  health_check {
    enabled             = true
    protocol            = "http"
    port                = 80
    path                = "/health.html"

    interval            = 30
    timeout             = 5
    healthy_threshold   = 2
    unhealthy_threshold = 2
    matcher             = ""
  }
    

}

resource "aws_lb_target_group_attachment" "mi_tg_attachment" {
  count            = 3
  target_group_arn = aws_lb_target_group.target_group-sumativa.arn
  target_id        = aws_instance.mi_instancia_ec2[count.index]
  port             = 80
}

resource "aws_lb_listener" "sumativa_listener" {
  load_balancer_arn = aws_lb_target_group.target_group-sumativa.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type             = ""
    target_group_arn = aws_lb.mi_alb.arn
  }
}