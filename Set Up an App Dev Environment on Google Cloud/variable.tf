

variable "bucket_name" {
  description = "(Optional) Preferred bucket name. If empty, Terraform will create a unique one. Must be globally unique if provided."
  type        = string
  default     = "qwiklabs-gcp-01-2cc1d1381573-bucket"
}

variable "topic_name" {
  description = "(Optional) Pub/Sub topic name. If empty, default will be used."
  type        = string
  default     = "topic-memories-933"
}

variable "function_name" {
  description = "(Optional) Cloud Function name. If empty, a default name will be used."
  type        = string
  default     = "memories-thumbnail-maker"
}

variable "previous_engineer_email" {
  description = "Email of the previous engineer to remove. Leave empty to skip removal."
  type        = string
  default     = "student-01-2c5ec60c1f47@qwiklabs.net"
}
#
#variable "remove_previous_engineer" {
#  description = "Set to true to attempt removal of previous engineer using gcloud (local-exec). Requires gcloud configured locally where Terraform runs." 
#  type        = bool
#  default     = true
#}