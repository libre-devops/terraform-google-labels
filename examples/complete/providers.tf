# default_labels puts the map on every resource this provider creates that takes labels, so no
# resource has to repeat it. static_labels is used rather than labels: a last_updated here would
# change every resource on every run. The project comes from the environment (GOOGLE_PROJECT),
# which the terraform-gcp action sets in CI.
provider "google" {
  region = local.region

  default_labels = module.labels.static_labels
}
