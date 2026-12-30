output "bucket_name" {
  description = "Name of the labelled bucket."
  value       = google_storage_bucket.this.name
}

output "labels" {
  description = "The label map produced by the module."
  value       = module.labels.labels
}
