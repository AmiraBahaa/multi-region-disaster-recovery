data "aws_ami" "amazon_linux_primary" {
  provider    = aws.primary
  most_recent = true
  owners      = ["amazon"]
  filter {
    name   = "name"
    values = ["al2023-ami-*-x86_64"]
  }
}

data "aws_ami" "amazon_linux_secondary" {
  provider    = aws.secondary
  most_recent = true
  owners      = ["amazon"]
  filter {
    name   = "name"
    values = ["al2023-ami-*-x86_64"]
  }
}

resource "aws_security_group" "app_primary" {
  provider = aws.primary
  name     = "${var.project_name}-app-primary"
  vpc_id   = aws_vpc.primary.id

  ingress {
    from_port       = 8000
    to_port         = 8000
    protocol        = "tcp"
    security_groups = [aws_security_group.alb_primary.id]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "aws_security_group" "app_secondary" {
  provider = aws.secondary
  name     = "${var.project_name}-app-secondary"
  vpc_id   = aws_vpc.secondary.id

  ingress {
    from_port       = 8000
    to_port         = 8000
    protocol        = "tcp"
    security_groups = [aws_security_group.alb_secondary.id]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "aws_launch_template" "primary" {
  provider      = aws.primary
  name_prefix   = "${var.project_name}-primary-"
  image_id      = data.aws_ami.amazon_linux_primary.id
  instance_type = var.instance_type

  network_interfaces {
    security_groups = [aws_security_group.app_primary.id]
  }

  user_data = base64encode(<<-EOF
    #!/bin/bash
    yum update -y
    yum install -y python3-pip
    pip3 install fastapi uvicorn
  EOF
  )
}

resource "aws_autoscaling_group" "primary" {
  provider            = aws.primary
  name                = "${var.project_name}-primary-asg"
  min_size            = var.primary_asg_min
  max_size            = var.primary_asg_max
  desired_capacity    = var.primary_asg_min
  vpc_zone_identifier = aws_subnet.primary_private[*].id
  target_group_arns   = [aws_lb_target_group.primary.arn]

  launch_template {
    id      = aws_launch_template.primary.id
    version = "$Latest"
  }
}

resource "aws_autoscaling_policy" "primary_scale_out" {
  provider               = aws.primary
  name                   = "${var.project_name}-primary-scale-out"
  autoscaling_group_name = aws_autoscaling_group.primary.name
  policy_type            = "TargetTrackingScaling"

  target_tracking_configuration {
    predefined_metric_specification {
      predefined_metric_type = "ASGAverageCPUUtilization"
    }
    target_value = 70.0
  }
}

resource "aws_launch_template" "secondary" {
  provider      = aws.secondary
  name_prefix   = "${var.project_name}-secondary-"
  image_id      = data.aws_ami.amazon_linux_secondary.id
  instance_type = var.instance_type

  network_interfaces {
    security_groups = [aws_security_group.app_secondary.id]
  }

  user_data = base64encode(<<-EOF
    #!/bin/bash
    yum update -y
    yum install -y python3-pip
    pip3 install fastapi uvicorn
  EOF
  )
}

# Warm standby — minimal capacity, scales up during failover
resource "aws_autoscaling_group" "secondary" {
  provider            = aws.secondary
  name                = "${var.project_name}-secondary-asg"
  min_size            = var.secondary_asg_min
  max_size            = var.secondary_asg_max
  desired_capacity    = var.secondary_asg_min
  vpc_zone_identifier = aws_subnet.secondary_private[*].id
  target_group_arns   = [aws_lb_target_group.secondary.arn]

  launch_template {
    id      = aws_launch_template.secondary.id
    version = "$Latest"
  }
}
