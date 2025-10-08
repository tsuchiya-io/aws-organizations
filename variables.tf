variable "aws_region" {
  description = "AWS region to deploy resources"
  type        = string
  default     = "ap-northeast-1"
}

variable "tags" {
  description = "Common tags applied to all resources"
  type        = map(string)
  default = {
    ManagedBy = "Terraform"
    Owner     = "Your Name"
  }
}

variable "yaml_path" {
  description = "YAML形式で記述したOU/SCP定義ファイルへのパス"
  type        = string
  default     = "config.yaml"
}