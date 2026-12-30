output "additional_labels" {
  description = "The additional_labels input as it is merged: values made safe unless normalise_values is false, empty values dropped."
  value       = local.additional_labels
}

output "core_labels" {
  description = "Just the core labels: environment, cost_centre, owner."
  value       = local.core_labels
}

output "deployed_labels" {
  description = "Just the deployed-from labels (deployed_branch, deployed_repo). Empty until those inputs are set."
  value       = local.deployed_labels
}

output "environment" {
  description = "The resolved (lower case) environment label value."
  value       = local.environment
}

# The limits are checked here, on the assembled map, so that a plan fails rather than an apply.
output "labels" {
  description = "The full merged label map to apply to resources (labels = module.labels.labels)."
  value       = local.labels

  precondition {
    condition     = length(local.labels) <= 64
    error_message = "The merged map has ${length(local.labels)} labels, and Google Cloud allows 64 on a resource."
  }

  precondition {
    condition     = length(local.invalid_label_keys) == 0
    error_message = "These label keys are outside what Google Cloud allows: ${join(", ", local.invalid_label_keys)}. A key is 1 to 63 lower case letters, digits, underscores and hyphens, and starts with a letter. The module does not rename keys."
  }

  precondition {
    condition     = length(local.invalid_label_values) == 0
    error_message = "The values of these labels are outside what Google Cloud allows: ${join(", ", local.invalid_label_values)}. A value is up to 63 lower case letters, digits, underscores and hyphens. Leave normalise_values at true to have the module make values safe."
  }
}

output "static_labels" {
  description = "The full merged label map without last_updated, for places where a label that changes every run is unwanted (for example the provider's default_labels, which would otherwise change every resource on every run)."
  value       = local.static_labels
}

output "timestamp_labels" {
  description = "Just the timestamp labels (last_updated). Empty when include_timestamp_labels is false."
  value       = local.timestamp_labels
}
