terraform {
  required_providers {
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = "~> 2.38.0"
    }
  }
}

provider "kubernetes" {
  config_path    = pathexpand("~/.kube/config")
  config_context = "docker-desktop"
}

variable "image" {
  description = "TaskTracker release image published by Jenkins."
  type        = string
  default     = "kittykatty/tasktracker:final-6"
}

locals {
  labels = { app = "tasktracker-final" }
}

resource "kubernetes_namespace_v1" "final" {
  metadata {
    name = "tasktracker-final"
  }
}

resource "kubernetes_deployment_v1" "app" {
  metadata {
    name      = "tasktracker"
    namespace = kubernetes_namespace_v1.final.metadata[0].name
  }

  spec {
    replicas = 1

    selector {
      match_labels = local.labels
    }

    template {
      metadata {
        labels = local.labels
      }

      spec {
        container {
          name  = "tasktracker"
          image = var.image

          port {
            container_port = 8080
          }
        }
      }
    }
  }
}

resource "kubernetes_service_v1" "app" {
  metadata {
    name      = "tasktracker"
    namespace = kubernetes_namespace_v1.final.metadata[0].name
  }

  spec {
    type     = "ClusterIP"
    selector = local.labels

    port {
      port        = 8081
      target_port = 8080
    }
  }
}