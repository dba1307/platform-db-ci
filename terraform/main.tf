terraform {
  required_providers {
    docker = {
      source  = "kreuzwerker/docker"
      version = "~> 3.0"
    }
  }
}

provider "docker" {}

resource "docker_image" "postgres_img" {
  name         = "postgres:16"
  keep_locally = true
}

resource "docker_volume" "pg_storage" {
  name = "${var.db_name}_data"
}

resource "docker_container" "postgres_db" {
  name  = "tf-${var.db_name}"
  image = docker_image.postgres_img.image_id

  env = [
    "POSTGRES_PASSWORD=${var.db_password}",
    "POSTGRES_DB=${var.db_name}"
  ]

  ports {
    internal = 5432
    external = var.external_port
  }

  volumes {
    volume_name    = docker_volume.pg_storage.name
    container_path = "/var/lib/postgresql/data"
  }
}
