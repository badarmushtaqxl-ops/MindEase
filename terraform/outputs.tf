output "backend_url" {
  value = "http://localhost:${var.host_port}/health"
}

output "container_name" {
  value = docker_container.backend.name
}
