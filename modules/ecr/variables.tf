variable "name" {
  description = "Nome do repositorio ECR."
  type        = string
}

variable "tagged_images_to_keep" {
  description = "Quantidade de imagens com tag mantidas pela lifecycle policy."
  type        = number
  default     = 30
}

variable "untagged_expiration_days" {
  description = "Dias ate a expiracao de imagens sem tag."
  type        = number
  default     = 7
}
