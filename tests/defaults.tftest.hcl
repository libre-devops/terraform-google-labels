# Plan-time tests for the labelling module. It creates no resources and needs no provider:
#   terraform init -backend=false && terraform test

variables {
  cost_centre = "1888/67"
  owner       = "platform@example.com"
  environment = "dev"
}

run "produces_core_labels" {
  command = plan

  assert {
    condition     = output.labels["environment"] == "dev"
    error_message = "environment should be lower case."
  }
  assert {
    condition     = output.labels["cost_centre"] == "1888-67"
    error_message = "The slash in a cost centre should become a hyphen."
  }
  assert {
    condition     = output.labels["owner"] == "platform-example-com"
    error_message = "An email address should be made safe for a label."
  }
}

run "lowers_the_environment" {
  command = plan

  variables {
    environment = "PRD"
  }

  assert {
    condition     = output.labels["environment"] == "prd" && output.environment == "prd"
    error_message = "environment should be lower case whatever case it is given in."
  }
}

run "trims_empty_deployed_labels" {
  command = plan

  assert {
    condition     = !contains(keys(output.labels), "deployed_branch") && !contains(keys(output.labels), "deployed_repo")
    error_message = "Empty deployed labels should be trimmed from the output."
  }
}

run "exposes_label_groups_separately" {
  command = plan

  assert {
    condition     = output.core_labels["cost_centre"] == "1888-67" && length(output.core_labels) == 3
    error_message = "core_labels should expose only the three core labels."
  }
  assert {
    condition     = contains(keys(output.timestamp_labels), "last_updated")
    error_message = "timestamp_labels should expose the last_updated label."
  }
  assert {
    condition     = length(output.deployed_labels) == 0
    error_message = "deployed_labels should be empty when no deployed_* inputs are set."
  }
}

run "sets_deployed_labels_when_supplied" {
  command = plan

  variables {
    deployed_branch = "main"
    deployed_repo   = "https://github.com/libre-devops/terraform-google-labels"
  }

  assert {
    condition     = output.labels["deployed_branch"] == "main"
    error_message = "deployed_branch should be set from the variable."
  }
  assert {
    condition     = output.labels["deployed_repo"] == "github-com-libre-devops-terraform-google-labels"
    error_message = "deployed_repo should lose its scheme and be made safe for a label."
  }
  assert {
    condition     = output.deployed_labels["deployed_branch"] == "main" && length(output.deployed_labels) == 2
    error_message = "deployed_labels should expose just the deployed-from labels when supplied."
  }
}

# A branch name is not something a caller chooses for Google Cloud, so it is made safe rather than refused.
run "makes_a_branch_name_safe" {
  command = plan

  variables {
    deployed_branch = "fix/#123~Tidy (retry)"
  }

  assert {
    condition     = output.labels["deployed_branch"] == "fix--123-tidy--retry-"
    error_message = "Upper case should be lowered and characters a label cannot hold should become hyphens."
  }
}

run "cuts_a_long_branch_name" {
  command = plan

  variables {
    deployed_branch = join("", [for i in range(30) : "0123456789"])
  }

  assert {
    condition     = length(output.labels["deployed_branch"]) == 63
    error_message = "A deployed label should be cut to the 63 characters Google Cloud allows."
  }
}

run "cuts_a_long_value" {
  command = plan

  variables {
    additional_labels = { notes = join("", [for i in range(10) : "0123456789"]) }
  }

  assert {
    condition     = length(output.labels["notes"]) == 63
    error_message = "A value should be cut to the 63 characters Google Cloud allows."
  }
}

run "additional_labels_win" {
  command = plan

  variables {
    additional_labels = { owner = "override@example.com", application = "demo" }
  }

  assert {
    condition     = output.labels["owner"] == "override-example-com"
    error_message = "additional_labels should override core labels (merged last)."
  }
  assert {
    condition     = output.labels["application"] == "demo"
    error_message = "additional_labels should be merged into the output."
  }
  assert {
    condition     = output.additional_labels["owner"] == "override-example-com"
    error_message = "The additional_labels output should carry the value as it is merged."
  }
}

run "drops_an_empty_additional_label" {
  command = plan

  variables {
    additional_labels = { notes = "" }
  }

  assert {
    condition     = !contains(keys(output.labels), "notes")
    error_message = "A label is never emitted blank."
  }
}

run "timestamp_fits_a_label" {
  command = plan

  assert {
    condition     = can(regex("^[0-9]{4}-[0-9]{2}-[0-9]{2}t[0-9]{2}-[0-9]{2}-[0-9]{2}z$", output.labels["last_updated"]))
    error_message = "last_updated should read like 2026-12-30t15-36-04z: no colons and no upper case."
  }
}

run "timestamp_can_be_disabled" {
  command = plan

  variables {
    include_timestamp_labels = false
  }

  assert {
    condition     = !contains(keys(output.labels), "last_updated")
    error_message = "last_updated should be omitted when include_timestamp_labels is false."
  }
}

run "static_labels_leave_out_the_timestamp" {
  command = plan

  variables {
    additional_labels = { application = "demo" }
  }

  assert {
    condition     = !contains(keys(output.static_labels), "last_updated")
    error_message = "static_labels should never carry last_updated."
  }
  assert {
    condition     = length(output.static_labels) == length(output.labels) - 1
    error_message = "static_labels should be the full map less the timestamp."
  }
}

run "takes_every_character_google_cloud_allows" {
  command = plan

  variables {
    additional_labels = { "téam_name-1" = "plätform_téam-1", "東京" = "東京" }
  }

  assert {
    condition     = output.labels["téam_name-1"] == "plätform_téam-1"
    error_message = "Lower case letters of any language, digits, underscores and hyphens should all pass unchanged."
  }
  assert {
    condition     = output.labels["東京"] == "東京"
    error_message = "A key may start with a letter of any language."
  }
}

run "takes_sixty_three_labels_without_a_warning" {
  command = plan

  variables {
    include_timestamp_labels = false
    additional_labels        = { for i in range(60) : "extra${i}" => "value" }
  }

  assert {
    condition     = length(output.labels) == 63
    error_message = "Sixty-three labels leave room for the provider's own and should pass."
  }
}

# Sixty-four is the limit, so the plan passes, with a warning that the provider adds one more.
run "warns_at_sixty_four_labels" {
  command = plan

  variables {
    include_timestamp_labels = false
    additional_labels        = { for i in range(61) : "extra${i}" => "value" }
  }

  expect_failures = [check.room_for_the_provider_label]
}

run "refuses_more_than_sixty_four_labels" {
  command = plan

  variables {
    include_timestamp_labels = false
    additional_labels        = { for i in range(62) : "extra${i}" => "value" }
  }

  expect_failures = [output.labels]
}

# The module makes values safe. It does not rename a key.
run "refuses_an_upper_case_key" {
  command = plan

  variables {
    additional_labels = { Application = "demo" }
  }

  expect_failures = [output.labels]
}

run "refuses_a_key_that_starts_with_a_digit" {
  command = plan

  variables {
    additional_labels = { "1team" = "platform" }
  }

  expect_failures = [output.labels]
}

run "refuses_a_key_that_is_too_long" {
  command = plan

  variables {
    additional_labels = { (join("", [for i in range(64) : "k"])) = "value" }
  }

  expect_failures = [output.labels]
}

# With normalise_values off the caller's values pass through as they are, and the module says so.
run "passes_values_through_when_asked" {
  command = plan

  variables {
    normalise_values  = false
    cost_centre       = "1888-67"
    owner             = "platform"
    additional_labels = { application = "demo_app" }
    deployed_branch   = "Feature/One"
  }

  expect_failures = [check.values_are_normalised]

  assert {
    condition     = output.labels["cost_centre"] == "1888-67" && output.labels["owner"] == "platform" && output.labels["application"] == "demo_app"
    error_message = "Values that are already safe should pass through unchanged."
  }
  assert {
    condition     = output.labels["deployed_branch"] == "feature-one"
    error_message = "A deployed label is made safe whatever normalise_values says."
  }
}

run "refuses_an_unsafe_value_when_not_normalising" {
  command = plan

  variables {
    normalise_values = false
    cost_centre      = "1888-67"
    owner            = "platform@example.com"
  }

  expect_failures = [output.labels, check.values_are_normalised]
}

run "refuses_a_value_that_is_too_long_when_not_normalising" {
  command = plan

  variables {
    normalise_values  = false
    cost_centre       = "1888-67"
    owner             = "platform"
    additional_labels = { notes = join("", [for i in range(64) : "v"]) }
  }

  expect_failures = [output.labels, check.values_are_normalised]
}
