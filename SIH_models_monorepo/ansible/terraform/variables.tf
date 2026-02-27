variable "aws_region" {
  description = "AWS region for all resources"
  type        = string
  default     = "ap-south-1"
}

variable "project_name" {
  description = "Project name used for tagging and naming resources"
  type        = string
  default     = "sih-models"
}

variable "key_name" {
  description = "Name of the AWS key pair"
  type        = string
  default     = "sih-deployer-key"
}

variable "abuse_instance_type" {
  description = "Instance type for Abuse Model"
  type        = string
  default     = "t2.small"
}

variable "abuse_volume_size" {
  description = "Root volume size (GB) for Abuse Model"
  type        = number
  default     = 8
}

variable "vision_instance_type" {
  description = "Instance type for Vision Model"
  type        = string
  default     = "t2.medium"
}

variable "vision_volume_size" {
  description = "Root volume size (GB) for Vision Model"
  type        = number
  default     = 20
}

variable "voice_instance_type" {
  description = "Instance type for Voice Model"
  type        = string
  default     = "t2.large"
}

variable "voice_volume_size" {
  description = "Root volume size (GB) for Voice Model"
  type        = number
  default     = 50
}
