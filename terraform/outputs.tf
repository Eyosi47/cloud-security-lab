output "lamp_server_public_ip" {
  description = "Public IP of LAMP server (target)"
  value       = aws_instance.lamp_server.public_ip
}

output "lamp_server_private_ip" {
  description = "Private IP of LAMP server"
  value       = aws_instance.lamp_server.private_ip
}

output "kali_pentest_public_ip" {
  description = "Public IP of Kali Linux (attacker)"
  value       = aws_instance.pentest_kali.public_ip
}

output "kali_pentest_private_ip" {
  description = "Private IP of Kali Linux"
  value       = aws_instance.pentest_kali.private_ip
}

output "vpc_id" {
  description = "VPC ID"
  value       = aws_vpc.security_lab.id
}

output "cloudwatch_log_group" {
  description = "CloudWatch log group for security events"
  value       = aws_cloudwatch_log_group.security_logs.name
}

output "lamp_ssh_command" {
  description = "SSH command to connect to LAMP server"
  value       = "ssh -i ~/.ssh/${var.key_name}.pem ubuntu@${aws_instance.lamp_server.public_ip}"
}

output "kali_ssh_command" {
  description = "SSH command to connect to Kali Linux"
  value       = "ssh -i ~/.ssh/${var.key_name}.pem kali@${aws_instance.pentest_kali.public_ip}"
}

output "lamp_url" {
  description = "URL to access LAMP server"
  value       = "http://${aws_instance.lamp_server.public_ip}"
}

output "scan_command" {
  description = "Nmap scan command to run from Kali"
  value       = "nmap -sV -sC -O ${aws_instance.lamp_server.private_ip}"
}
