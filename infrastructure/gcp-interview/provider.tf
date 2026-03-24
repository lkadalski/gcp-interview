terraform {
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 6.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
  }

  backend "gcs" {
    bucket = "tf-state-gcp-interview"
    prefix = "cloudrun-devops-task/"
  }
}

provider "google" {
  project = var.project_id
  region  = var.region
}
