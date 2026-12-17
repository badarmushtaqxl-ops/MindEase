# MindEase - Infrastructure as Code (Terraform + Docker provider)
# Commands (terraform folder mein): terraform init -> terraform plan -> terraform apply
terraform {
  required_providers {
    docker = {
      source  = "kreuzwerker/docker"
      version = "~> 3.0"
    }
  }
}

provider "docker" {
  host = var.docker_host
}

locals {
  # backend/.env ki lines -> container environment variables
  # Inside the container "localhost" is the container itself, so URLs pointing at
  # localhost / 127.0.0.1 (local dev DB on 54330, local Supabase) go to the host instead.
  env_lines = [
    for l in split("\n", replace(file(var.env_file), "\r", "")) :
    replace(trimspace(l), "/(@|//)(localhost|127\\.0\\.0\\.1)([:/]|$)/", "$${1}host.docker.internal$${3}")
    if trimspace(l) != "" && !startswith(trimspace(l), "#")
  ]
}

resource "docker_network" "mindease_net" {
  name = "mindease-tf-net"
}

resource "docker_image" "backend" {
  name = "mindease-backend-tf:latest"
  build {
    context    = abspath("${path.module}/../backend")
    dockerfile = abspath("${path.module}/../backend/Dockerfile")
    # BuildKit (buildx) builder of Docker Desktop: the provider's legacy builder
    # corrupts the build context on Windows ("invalid deflate data").
    builder = var.docker_builder
  }
  triggers = {
    dockerfile = filesha1("${path.module}/../backend/Dockerfile")
  }
}

resource "docker_container" "backend" {
  name    = "mindease-backend-tf"
  image   = docker_image.backend.image_id
  restart = "unless-stopped"
  env     = concat(local.env_lines, ["APP_MODULE=${var.app_module}"])

  ports {
    internal = 8000
    external = var.host_port
  }

  networks_advanced {
    name = docker_network.mindease_net.name
  }

  # Lets the container reach the laptop (dev DB on 54330, local Supabase)
  host {
    host = "host.docker.internal"
    ip   = "host-gateway"
  }
}
