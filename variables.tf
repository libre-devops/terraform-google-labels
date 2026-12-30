variable "additional_labels" {
  description = "Extra labels merged last, so they override any label the module produces. A key must already be a valid label key (the module does not rename keys); values are made safe like every other value unless normalise_values is false."
  type        = map(string)
  default     = {}
  nullable    = false
}

variable "cost_centre" {
  description = "cost_centre label value (for example 1888/67, which Google Cloud holds as 1888-67)."
  type        = string

  validation {
    condition     = length(trimspace(var.cost_centre)) > 0
    error_message = "cost_centre must not be empty."
  }
}

variable "deployed_branch" {
  description = "Git branch the deployment came from, emitted as a deployed_branch label. The module cannot read git, so pass this in. In CI the terraform-gcp action exports TF_VAR_deployed_branch, so declare a matching root variable in your stack and forward it here (deployed_branch = var.deployed_branch). Empty is omitted. It is always made safe for a label, whatever normalise_values says."
  type        = string
  default     = ""
  nullable    = false
}

variable "deployed_repo" {
  description = "Repository URL the deployment came from, emitted as a deployed_repo label without its scheme (https://). The module cannot read git, so pass this in. In CI the terraform-gcp action exports TF_VAR_deployed_repo, so declare a matching root variable in your stack and forward it here (deployed_repo = var.deployed_repo). Empty is omitted. It is always made safe for a label, whatever normalise_values says."
  type        = string
  default     = ""
  nullable    = false
}

variable "environment" {
  description = "Environment / lifecycle stage. Defaults to the Terraform workspace. Lower case in the environment label."
  type        = string
  default     = null

  validation {
    condition     = var.environment == null ? true : contains(["poc", "mvp", "dev", "tst", "stg", "uat", "ppd", "prd"], lower(var.environment))
    error_message = "environment must be one of poc, mvp, dev, tst, stg, uat, ppd, prd (any case)."
  }
}

variable "include_timestamp_labels" {
  description = "Add a last_updated label set to the plan timestamp. It changes every run (a diff each plan); set false to omit it."
  type        = bool
  default     = true
  nullable    = false
}

variable "normalise_values" {
  description = "Make every label value safe for Google Cloud: lower case, each character a label cannot hold becomes a hyphen, and the value is cut to 63 characters. This is what lets you pass an email address or a cost centre such as 1888/67 as it is. Set false to pass your values through untouched; the plan then fails on a value Google Cloud would refuse."
  type        = bool
  default     = true
  nullable    = false
}

variable "owner" {
  description = "owner label value: an email address or an accountable team (for example platform@example.com, which Google Cloud holds as platform-example-com)."
  type        = string

  validation {
    condition     = length(trimspace(var.owner)) > 0
    error_message = "owner must not be empty."
  }
}
