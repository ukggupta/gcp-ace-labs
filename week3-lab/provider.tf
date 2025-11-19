provider "google" {
  project = var.project_id
  region  = var.region
  zone    = var.zone
}

terraform {
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 4.0"
    }
  }
}

variable "project_id" {
  description = "The ID of the GCP project"
  type        = string
  default     = "qwiklabs-gcp-01-2cc1d1381573"
}

variable "region" {
  description = "The region to deploy resources"
  type        = string
  default     = "us-west1"
}

variable "zone" {
  description = "The zone to deploy resources"
  type        = string
  default     = "us-west1-c"
}