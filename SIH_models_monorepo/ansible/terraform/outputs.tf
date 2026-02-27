output "abuse_ip" {
  description = "Public IP of the Abuse Model instance"
  value       = aws_instance.abuse_model.public_ip
}

output "vision_ip" {
  description = "Public IP of the Vision Model instance"
  value       = aws_instance.vision_model.public_ip
}

output "voice_ip" {
  description = "Public IP of the Voice Model instance"
  value       = aws_instance.voice_model.public_ip
}

output "abuse_instance_id" {
  description = "Instance ID of the Abuse Model"
  value       = aws_instance.abuse_model.id
}

output "vision_instance_id" {
  description = "Instance ID of the Vision Model"
  value       = aws_instance.vision_model.id
}

output "voice_instance_id" {
  description = "Instance ID of the Voice Model"
  value       = aws_instance.voice_model.id
}

output "ssh_commands" {
  description = "SSH commands to connect to each instance"
  value = {
    abuse  = "ssh -i ~/.ssh/id_rsa ubuntu@${aws_instance.abuse_model.public_ip}"
    vision = "ssh -i ~/.ssh/id_rsa ubuntu@${aws_instance.vision_model.public_ip}"
    voice  = "ssh -i ~/.ssh/id_rsa ubuntu@${aws_instance.voice_model.public_ip}"
  }
}
