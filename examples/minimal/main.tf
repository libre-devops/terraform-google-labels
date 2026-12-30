locals {
  region = lookup(var.regions, var.loc, "europe-west2")
}

# Minimal call: the two required inputs (cost_centre, owner), given the way you would write them
# anywhere. The module makes them safe for a label (1888-67, platform-example-com). Environment
# defaults to the Terraform workspace. deployed_branch / deployed_repo are forwarded from root
# variables that the action fills in CI (TF_VAR_*), the standard pattern for those two labels.
module "labels" {
  source = "../../"

  cost_centre     = "1888/67"
  owner           = "platform@example.com"
  deployed_branch = var.deployed_branch
  deployed_repo   = var.deployed_repo
}

# Bucket names are unique across Google Cloud, so the name ends in a few random characters.
resource "random_string" "suffix" {
  length  = 6
  special = false
  upper   = false
}

# The label map on a resource: an empty bucket, which costs nothing. It is closed to the public,
# IAM only and versioned, as any bucket should be.
resource "google_storage_bucket" "this" {
  name     = "bkt-${var.short}-${var.loc}-${terraform.workspace}-labels-${random_string.suffix.result}"
  location = upper(local.region)

  labels                      = module.labels.labels
  public_access_prevention    = "enforced"
  uniform_bucket_level_access = true

  versioning {
    enabled = true
  }
}
