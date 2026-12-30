###############################################################################
# Libre DevOps labelling module
#
# Produces one validated, merged label map for Google Cloud resources, plus each label group on its
# own so callers can take just a subset (for example only the timestamp or the deployed-from
# labels). It creates no resources; it computes labels. Merge order (last wins): core (environment,
# cost_centre, owner), the last_updated plan timestamp, the deployed-from git context, then
# additional_labels. Each group has null/empty values trimmed, so any output is usable as-is.
###############################################################################
locals {
  # The characters Google Cloud allows in a label key or value: lower case letters of any language,
  # digits, underscores and hyphens. There are no upper case letters, spaces, dots, slashes or @.
  label_characters = "\\p{Ll}\\p{Lo}\\p{Nd}_-"

  # A key starts with a letter and is 1 to 63 characters. A value is up to 63 and may be empty.
  label_length = 63

  # Environment defaults to the Terraform workspace and is lower case for a consistent label value.
  environment = lower(coalesce(var.environment, terraform.workspace))

  core_inputs = {
    environment = local.environment
    cost_centre = var.cost_centre
    owner       = var.owner
  }

  # The caller's own values. Made safe by default: lower case, each character a label cannot hold
  # becomes a hyphen, cut to 63 characters. With normalise_values = false they pass through
  # untouched, and the checks on the labels output fail the plan on one Google Cloud would refuse.
  core_labels = { for k, v in local.core_inputs : k => (
    var.normalise_values ? substr(replace(lower(trimspace(v)), "/[^${local.label_characters}]/", "-"), 0, local.label_length) : v
  ) if v != null && v != "" }

  additional_labels = { for k, v in var.additional_labels : k => (
    var.normalise_values ? substr(replace(lower(trimspace(v)), "/[^${local.label_characters}]/", "-"), 0, local.label_length) : v
  ) if v != null && v != "" }

  # last_updated reflects the plan time (UTC). It changes on every run, so it shows a diff each
  # plan; set include_timestamp_labels = false if that noise is unwanted. A label cannot hold a
  # colon or an upper case letter, so the timestamp reads 2026-12-30t15-36-04z.
  timestamp_labels = var.include_timestamp_labels ? {
    last_updated = formatdate("YYYY-MM-DD't'hh-mm-ss'z'", plantimestamp())
  } : {}

  # Where the deployment came from. Trimmed so it is empty until deployed_branch / deployed_repo
  # are supplied (the terraform-gcp action sets them in CI; see the variable descriptions). Neither
  # is something a caller chooses for Google Cloud, so both are always made safe, whatever
  # normalise_values says: a branch name should never be what fails a plan. The repository loses
  # its scheme (https://) first, which would only become hyphens.
  deployed_labels = { for k, v in {
    deployed_branch = var.deployed_branch
    deployed_repo   = replace(var.deployed_repo, "/^[A-Za-z][A-Za-z0-9+.-]*:\\/\\//", "")
  } : k => substr(replace(lower(trimspace(v)), "/[^${local.label_characters}]/", "-"), 0, local.label_length) if v != null && v != "" }

  # Everything except the timestamp, for places where a label change has a cost or is simply noise
  # (the provider's default_labels would otherwise change every resource on every run).
  static_labels = { for k, v in merge(
    local.core_labels,
    local.deployed_labels,
    local.additional_labels,
  ) : k => v if v != null && v != "" }

  # The full set. additional_labels is merged last so it overrides any group; a final trim drops
  # any null/empty value an override might have introduced.
  labels = { for k, v in merge(
    local.core_labels,
    local.timestamp_labels,
    local.deployed_labels,
    local.additional_labels,
  ) : k => v if v != null && v != "" }

  # Found at plan instead of at apply.
  invalid_label_keys = [
    for k in keys(local.labels) : k
    if !can(regex("^[\\p{Ll}\\p{Lo}][${local.label_characters}]{0,${local.label_length - 1}}$", k))
  ]
  invalid_label_values = [
    for k, v in local.labels : k
    if !can(regex("^[${local.label_characters}]{0,${local.label_length}}$", v))
  ]
}
