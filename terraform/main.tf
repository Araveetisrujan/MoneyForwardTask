terraform {
  required_version = ">= 1.5.0"

  required_providers {
    helm = {
      source  = "hashicorp/helm"
      version = "~> 2.13"
    }
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = "~> 2.30"
    }
  }
}

provider "helm" {
  kubernetes {
    config_path = "~/.kube/config"
  }
}

resource "helm_release" "ml_api" {
  name             = "ml-api-prod"
  namespace        = "ml-prod"
  create_namespace = true

  # Example OCI chart location:
  repository = "oci://ghcr.io/example/helm"
  chart      = "ml-api"
  version    = "0.1.0"

  values = [
    file("${path.module}/../charts/ml-api/values-prod.yaml")
  ]

  set {
    name  = "image.repository"
    value = "ghcr.io/example/ml-api"
  }

  set {
    name  = "image.tag"
    value = "1.0.0"
  }
}
