output "bucket_name" {
  value = google_storage_bucket.memories_bucket.name
}

output "pubsub_topic" {
  value = google_pubsub_topic.memories_topic.name
}

output "function_name" {
  value = google_cloudfunctions2_function.thumbnail_generator.name
}