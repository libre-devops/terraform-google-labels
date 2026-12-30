<!--
  Header for the complete example README. Edit this file, then run `just docs`
  (or ./Sort-LdoTerraform.ps1 -IncludeExamples) to regenerate the section between the markers.
  The example's main.tf is embedded into the README automatically (see .terraform-docs.yml).
-->
<div align="center">
  <a href="https://libredevops.org">
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset="https://libredevops.org/assets/libre-devops-white.png">
      <img alt="Libre DevOps" src="https://libredevops.org/assets/libre-devops-black.png" width="200">
    </picture>
  </a>
</div>

# Complete example

Every input of this module, with the label map set once on the provider's `default_labels`. The
environment comes from the Terraform workspace (`terraform.workspace`), not a variable. Run it with
`just e2e complete`, which applies the stack then always destroys it.

[![Terraform Registry](https://img.shields.io/badge/registry-libre--devops-7B42BC?logo=terraform&logoColor=white)](https://registry.terraform.io/namespaces/libre-devops)

<!-- BEGIN_TF_DOCS -->
## Example configuration

```hcl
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
```

## Requirements

| Name | Version |
| ---- | ------- |
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.17.0, < 2.0.0 |
| <a name="requirement_google"></a> [google](#requirement\_google) | >= 8.0.0, < 9.0.0 |
| <a name="requirement_random"></a> [random](#requirement\_random) | >= 3.6.0, < 4.0.0 |

## Providers

| Name | Version |
| ---- | ------- |
| <a name="provider_google"></a> [google](#provider\_google) | >= 8.0.0, < 9.0.0 |
| <a name="provider_random"></a> [random](#provider\_random) | >= 3.6.0, < 4.0.0 |

## Modules

| Name | Source | Version |
| ---- | ------ | ------- |
| <a name="module_labels"></a> [labels](#module\_labels) | ../../ | n/a |

## Resources

| Name | Type |
| ---- | ---- |
| [google_storage_bucket.this](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/storage_bucket) | resource |
| [random_string.suffix](https://registry.terraform.io/providers/hashicorp/random/latest/docs/resources/string) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_deployed_branch"></a> [deployed\_branch](#input\_deployed\_branch) | Git branch the deployment came from. Auto-filled in CI from TF\_VAR\_deployed\_branch. | `string` | `""` | no |
| <a name="input_deployed_repo"></a> [deployed\_repo](#input\_deployed\_repo) | Repository URL the deployment came from. Auto-filled in CI from TF\_VAR\_deployed\_repo. | `string` | `""` | no |
| <a name="input_loc"></a> [loc](#input\_loc) | Outfix: short Google Cloud region code used in resource names (for example euw2). | `string` | `"euw2"` | no |
| <a name="input_regions"></a> [regions](#input\_regions) | Map of short region codes to Google Cloud region names. | `map(string)` | <pre>{<br/>  "eun1": "europe-north1",<br/>  "euw1": "europe-west1",<br/>  "euw2": "europe-west2",<br/>  "use1": "us-east1"<br/>}</pre> | no |
| <a name="input_short"></a> [short](#input\_short) | Infix: short product code used in resource names. | `string` | `"ldo"` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_bucket_name"></a> [bucket\_name](#output\_bucket\_name) | Name of the labelled bucket. |
| <a name="output_labels"></a> [labels](#output\_labels) | The label map produced by the module. |
<!-- END_TF_DOCS -->
