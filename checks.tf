# check blocks run after every plan and apply and emit a warning (without blocking) when an
# invariant is violated. They are the place to enforce module-wide consistency.

# The merged output must always carry the three core labels, non-empty. Variable validation enforces
# the inputs; this guards the assembled result (for example after additional_labels overrides).
check "core_labels_present" {
  assert {
    condition = alltrue([
      for k in ["environment", "cost_centre", "owner"] :
      contains(keys(local.labels), k) && trimspace(local.labels[k]) != ""
    ])
    error_message = "The core labels environment, cost_centre and owner must all be present and non-empty in the output."
  }
}

# The google provider adds a label of its own to what it creates (goog-terraform-provisioned),
# unless add_terraform_attribution_label is false on the provider. A full map of 64 then makes 65,
# which Google Cloud refuses at apply. More than 64 is not a warning: the labels output fails the plan.
check "room_for_the_provider_label" {
  assert {
    condition     = length(local.labels) != 64
    error_message = "The merged map has 64 labels, the most Google Cloud allows. The google provider adds goog-terraform-provisioned unless add_terraform_attribution_label is false, which would make 65."
  }
}

# Sensible defaults win: values are made safe unless the caller turns that off.
check "values_are_normalised" {
  assert {
    condition     = var.normalise_values
    error_message = "normalise_values is false, so your label values are passed through as they are and the plan fails on one Google Cloud would refuse."
  }
}
