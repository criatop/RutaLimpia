output "queue_url" { value = aws_sqs_queue.asignaciones.url }
output "lambda_function_name" { value = aws_lambda_function.asignaciones.function_name }
output "manager_public_ip" { value = aws_instance.manager[0].public_ip }
output "worker_public_ips" { value = aws_instance.worker[*].public_ip }
output "manager_private_ip" { value = aws_instance.manager[0].private_ip }
output "worker_private_ips" { value = aws_instance.worker[*].private_ip }
