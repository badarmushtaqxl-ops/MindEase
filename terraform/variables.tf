variable "docker_host" {
  description = "Windows par Docker Desktop ka address"
  type        = string
  default     = "npipe:////.//pipe//docker_engine"
}

variable "env_file" {
  description = "Backend secrets file"
  type        = string
  default     = "../backend/.env"
}

variable "app_module" {
  description = "FastAPI app path (file:variable)"
  type        = string
  default     = "app.main:app"
}

variable "host_port" {
  description = "Terraform wala backend is port par (compose wala 8000 par hai)"
  type        = number
  default     = 8001
}

variable "docker_builder" {
  description = "buildx builder for the backend image (docker buildx ls)"
  type        = string
  default     = "default"
}
