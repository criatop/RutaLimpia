data "aws_ami" "amazon_linux" {
  most_recent = true
  owners      = ["amazon"]
  filter {
    name   = "name"
    values = ["al2023-ami-2023.*-x86_64"]
  }
}

resource "aws_sqs_queue" "asignaciones_dlq" {
  name_prefix = "${var.project_name}-asignaciones-dlq-"
}

resource "aws_sqs_queue" "asignaciones" {
  name_prefix                = "${var.project_name}-asignaciones-"
  visibility_timeout_seconds = 30
  redrive_policy = jsonencode({
    deadLetterTargetArn = aws_sqs_queue.asignaciones_dlq.arn
    maxReceiveCount     = 3
  })
}

data "archive_file" "lambda_zip" {
  type        = "zip"
  source_dir  = "../lambda/asignaciones"
  output_path = "${path.module}/lambda.zip"
}

data "aws_iam_role" "lambda_role" {
  name = var.lambda_role_name
}

resource "aws_lambda_function" "asignaciones" {
  function_name    = "${var.project_name}-asignaciones"
  role             = data.aws_iam_role.lambda_role.arn
  runtime          = "python3.12"
  handler          = "handler.lambda_handler"
  filename         = data.archive_file.lambda_zip.output_path
  source_code_hash = data.archive_file.lambda_zip.output_base64sha256
  environment {
    variables = { SOLICITUDES_URL = "" }
  }
}

resource "aws_lambda_permission" "sqs" {
  statement_id  = "AllowExecutionFromSQS"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.asignaciones.function_name
  principal     = "sqs.amazonaws.com"
  source_arn    = aws_sqs_queue.asignaciones.arn
}

resource "aws_lambda_event_source_mapping" "sqs" {
  event_source_arn = aws_sqs_queue.asignaciones.arn
  function_name    = aws_lambda_function.asignaciones.arn
  batch_size       = 10
}

data "aws_vpc" "default" {
  default = true
}

resource "aws_security_group" "swarm" {
  name_prefix = "${var.project_name}-swarm-"
  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }
  dynamic "ingress" {
    for_each = [2377, 7946, 8080, 8761]
    content {
      from_port   = ingress.value
      to_port     = ingress.value
      protocol    = "tcp"
      cidr_blocks = [data.aws_vpc.default.cidr_block]
    }
  }
  dynamic "ingress" {
    for_each = [7946, 4789]
    content {
      from_port   = ingress.value
      to_port     = ingress.value
      protocol    = "udp"
      cidr_blocks = [data.aws_vpc.default.cidr_block]
    }
  }
  ingress {
    from_port   = 8080
    to_port     = 8080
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

resource "aws_instance" "manager" {
  count                  = var.manager_count
  ami                    = data.aws_ami.amazon_linux.id
  instance_type          = var.instance_type
  key_name               = var.key_name != "" ? var.key_name : null
  vpc_security_group_ids = [aws_security_group.swarm.id]
  user_data              = <<-EOT
    #!/bin/bash
    dnf install -y docker
    systemctl enable --now docker
    docker swarm init --advertise-addr ${var.swarm_advertise_addr != "" ? var.swarm_advertise_addr : "$(hostname -i)"}
    docker swarm join-token worker
  EOT
  tags                   = { Name = "${var.project_name}-manager-${count.index}" }
}

resource "aws_instance" "worker" {
  count                  = var.worker_count
  ami                    = data.aws_ami.amazon_linux.id
  instance_type          = var.instance_type
  key_name               = var.key_name != "" ? var.key_name : null
  vpc_security_group_ids = [aws_security_group.swarm.id]
  user_data              = <<-EOT
    #!/bin/bash
    dnf install -y docker
    systemctl enable --now docker
  EOT
  tags                   = { Name = "${var.project_name}-worker-${count.index}" }
}
