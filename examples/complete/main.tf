locals {
  region = lookup(var.regions, var.loc, "europe-west2")
}

# Complete call: every input exercised. environment is set explicitly to a valid stage code, the
# deployed-from context is forwarded from root variables (the terraform-gcp action fills them in CI
# via TF_VAR_*), and extra labels are merged in. normalise_values is at its default, written out to
# show the switch: the values below are given as you would write them anywhere.
module "labels" {
  source = "../../"

  environment = "prd"
  cost_centre = "1888/67"
  owner       = "platform@example.com"

  include_timestamp_labels = true
  normalise_values         = true

  deployed_branch = var.deployed_branch
  deployed_repo   = var.deployed_repo

  additional_labels = {
    application = "terraform-google-labels"
    managed_by  = "Terraform"
  }
}

# Bucket names are unique across Google Cloud, so the name ends in a few random characters.
resource "random_string" "suffix" {
  length  = 6
  special = false
  upper   = false
}

# The provider's default_labels (providers.tf) already carry static_labels, so this bucket sets only
# the timestamp itself. It is empty, which costs nothing, closed to the public, IAM only and versioned.
resource "google_storage_bucket" "this" {
  name     = "bkt-${var.short}-${var.loc}-${terraform.workspace}-labels-${random_string.suffix.result}"
  location = upper(local.region)

  labels                      = module.labels.timestamp_labels
  public_access_prevention    = "enforced"
  uniform_bucket_level_access = true

  versioning {
    enabled = true
  }
}
