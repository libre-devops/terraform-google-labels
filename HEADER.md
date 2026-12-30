<!--
  Keep the title and badges OUTSIDE the centered <div>: the Terraform Registry's markdown renderer
  does not parse markdown inside an HTML block, so a # heading or [![badge]] in the div renders as
  literal text on the registry. Only the logo (HTML) goes in the div.
-->
<div align="center">
  <a href="https://libredevops.org">
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset="https://libredevops.org/assets/libre-devops-white.png">
      <img alt="Libre DevOps" src="https://libredevops.org/assets/libre-devops-black.png" width="300">
    </picture>
  </a>
</div>

# Terraform Google Labels

A small module that produces one validated, merged label map for Google Cloud resources.

[![CI](https://github.com/libre-devops/terraform-google-labels/actions/workflows/ci.yml/badge.svg)](https://github.com/libre-devops/terraform-google-labels/actions/workflows/ci.yml)
[![Release](https://img.shields.io/github/v/release/libre-devops/terraform-google-labels?sort=semver&label=release)](https://github.com/libre-devops/terraform-google-labels/releases/latest)
[![Terraform Registry](https://img.shields.io/badge/registry-libre--devops-7B42BC?logo=terraform&logoColor=white)](https://registry.terraform.io/namespaces/libre-devops)
[![License](https://img.shields.io/github/license/libre-devops/terraform-google-labels)](./LICENSE)

---

## Overview

This module computes a consistent label map and creates no resources, so it requires no provider.
Call it once and apply its output to your resources (`labels = module.labels.labels`). It needs two
inputs (`cost_centre` and `owner`), takes an optional `environment` that defaults to the workspace,
and assembles the rest:

| Label | Source |
|-------|--------|
| `environment` | `environment` (lower case), defaults to the Terraform workspace |
| `cost_centre` | `cost_centre` (for example `1888/67`, held as `1888-67`) |
| `owner` | `owner` (for example `platform@example.com`, held as `platform-example-com`) |
| `last_updated` | the plan timestamp, when `include_timestamp_labels` is true (default) |
| `deployed_branch`, `deployed_repo` | the `deployed_branch` / `deployed_repo` inputs (see "CI-derived labels" below); omitted when empty |
| anything in `additional_labels` | merged last, so it overrides any of the above |

Empty or null values are trimmed, so a label is never emitted blank.

As well as the full `labels` output, each group is exposed on its own so you can apply just a
subset: `core_labels`, `timestamp_labels`, `deployed_labels` and `additional_labels` (plus
`environment`), each trimmed the same way. `static_labels` is the full map without `last_updated`.

### What the module does for you

A Google Cloud label holds far less than an Azure or AWS tag: no upper case, no spaces, and none
of `@ . / :`. So the values you would write anywhere else are refused as they stand. The module
makes them safe by default, and every default has a switch:

| Setting | Default | Why | To change it |
|---------|---------|-----|--------------|
| Values made safe | On: lower case, each character a label cannot hold becomes a hyphen, cut to 63 characters | An owner's email address or a cost centre with a slash would otherwise fail the apply | `normalise_values = false` passes your values through untouched, and the plan fails on one Google Cloud would refuse |
| `deployed_branch` and `deployed_repo` made safe | Always | Nobody chooses a branch name for Google Cloud, so it should never be what fails a plan | Leave the input empty to omit the label |
| `last_updated` | On | It shows when a resource was last planned | `include_timestamp_labels = false`, or use `static_labels` |
| Limits checked | At plan | A label Google Cloud refuses fails the apply, part of the way through | Not a switch: fix the label |

Keys are yours: the module never renames one. A key in `additional_labels` that Google Cloud would
refuse fails the plan, with its name in the message.

### Google Cloud label limits

| Limit | Rule |
|-------|------|
| Labels on a resource | 64 at most |
| Key | 1 to 63 characters, starting with a letter |
| Value | up to 63 characters |
| Characters | lower case letters of any language, digits, underscores and hyphens |

The google provider adds a label of its own to what it creates (`goog-terraform-provisioned`),
unless `add_terraform_attribution_label` is false on the provider. A map of exactly 64 labels
therefore passes the plan with a warning, because one more would be refused.

### CI-derived labels

The module cannot read git itself (it is pure HCL and pulls in no providers), so `deployed_branch`
and `deployed_repo` are plain inputs. Terraform's `TF_VAR_*` only populates *root* variables, not a
child module's inputs, so the chain is: the `terraform-gcp` action exports `TF_VAR_deployed_branch`
and `TF_VAR_deployed_repo` in CI, your stack declares matching root variables (auto-filled from those),
and forwards them to this module. They are empty (and omitted from the labels) when run locally.

```hcl
variable "deployed_branch" { type = string, default = "" } # auto-filled by TF_VAR_deployed_branch in CI
variable "deployed_repo"   { type = string, default = "" } # auto-filled by TF_VAR_deployed_repo in CI

module "labels" {
  source = "libre-devops/labels/google"

  cost_centre     = "1888/67"
  owner           = "platform@example.com"
  deployed_branch = var.deployed_branch
  deployed_repo   = var.deployed_repo
}
```

The repository loses its scheme first, so `https://github.com/libre-devops/terraform-google-labels`
is held as `github-com-libre-devops-terraform-google-labels`.

## Azure equivalent

| Azure                       | Google Cloud                                    | Notes                                                                                                                                                                                                                                                                                      |
|-----------------------------|-------------------------------------------------|--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| Azure Resource Manager tags | Google Cloud labels                             | Azure allows 50 tags on a resource, with a name of up to 512 characters and a value of up to 256, in mixed case and with most punctuation. Google Cloud allows 64 labels, with a key and a value of up to 63 characters each, in lower case letters, digits, underscores and hyphens only. |
| Microsoft Cost Management   | Cloud Billing (reports and the BigQuery export) | Both break a bill down by tag or label with nothing to switch on first. Cloud Billing reports show a label's cost only from the day it was set, and cannot filter by a label set on a project.                                                                                             |
| Azure Policy                | Organisation Policy Service                     | Azure Policy reads the same tags that carry cost. A Google Cloud label is an annotation only: a condition on an organisation policy or an IAM binding reads a Resource Manager tag, which is a different thing and which this module does not create.                                      |

Libre DevOps Azure module: [terraform-azurerm-tags](https://github.com/libre-devops/terraform-azurerm-tags).

## Usage

Pass the map to each module or resource by reference:

```hcl
module "labels" {
  source  = "libre-devops/labels/google"
  version = "~> 8.0"

  cost_centre = var.cost_centre
  owner       = var.owner
  # environment defaults to the Terraform workspace
}

resource "google_storage_bucket" "this" {
  name     = "bkt-${var.short}-${var.loc}-${terraform.workspace}-001"
  location = "EUROPE-WEST2"
  labels   = module.labels.labels

  public_access_prevention    = "enforced"
  uniform_bucket_level_access = true
}
```

Or set it once on the provider, and every resource that provider creates which takes labels
carries it:

```hcl
provider "google" {
  region = local.region

  default_labels = module.labels.static_labels
}
```

The `last_updated` label changes on every run, so it shows a diff each plan; set
`include_timestamp_labels = false` to omit it. In `default_labels` it would change every resource
on every run, so use `static_labels` there.

`cost_centre` and `owner` split the bill in Cloud Billing reports, and in the BigQuery export, with
nothing to activate first. A report shows a label's cost from the day the label was set.

## Examples

- [`examples/minimal`](./examples/minimal) - the two required inputs only, with the map set on a
  resource.
- [`examples/complete`](./examples/complete) - every input, with the map set on the provider's
  `default_labels`.

## Tests and policies

`just test` runs the native Terraform tests in [`tests/`](./tests): plan-time, with no provider and
no cloud credentials. They cover each label group, the values made safe, every limit at its edge,
and the switches.

Terraform policies: none. This module creates no resources, so there is nothing for a policy to
judge. A Libre DevOps module that creates resources carries its own, in `policies/`.

## Developing

Local work needs **PowerShell 7+** and **[`just`](https://github.com/casey/just)**; the recipes wrap
the [LibreDevOpsHelpers](https://www.powershellgallery.com/packages/LibreDevOpsHelpers) module (the
same engine the `libre-devops/terraform-gcp` action runs). Install just with `brew install just`,
or `uv tool add rust-just` then `uv run just <recipe>`.

Run `just` to list recipes: `just validate`, `just scan`, `just pwsh-analyze`, `just test`,
`just plan`/`just apply`/`just destroy`/`just e2e` (mirror the action), and `just docs`. The live
recipes read the state bucket from `GCP_TFSTATE_BUCKET` and sign in with your own
`gcloud auth application-default login`: no keys. Release with
`just increment-release [patch|minor|major]`; the Terraform Registry picks up the tag.

## Security scan exceptions

This module is scanned with [Trivy](https://github.com/aquasecurity/trivy); HIGH and CRITICAL
findings fail the build. Any waiver is a deliberate, reviewed decision, never a way to quiet a
finding that should be fixed. Waivers live in [`.trivyignore.yaml`](./.trivyignore.yaml) and are
mirrored in the table below so the reason is auditable.

| Trivy ID | Resource | Finding | Justification |
|----------|----------|---------|---------------|
| GCP-0066 | The example buckets (`examples/*/main.tf`) | Cloud Storage buckets should be encrypted with a customer-managed key (LOW) | The example bucket lives for the length of a test run and holds nothing, so it uses Google-managed keys. A real stack that needs a customer-managed key sets one on its own bucket. |
| GCP-0077 | The example buckets (`examples/*/main.tf`) | Cloud Storage bucket logging not enabled (MEDIUM) | The example bucket lives for the length of a test run and holds nothing, so it has no bucket for usage logs. Access to a real bucket is recorded by Cloud Audit Logs data access logs, which the organisation bootstrap turns on. |

## Reference

The Requirements, Providers, Inputs, Outputs, and Resources below are generated by `terraform-docs`.
