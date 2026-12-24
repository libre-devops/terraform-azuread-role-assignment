# The grants this module warns about, because they can lead to control of the tenant. In an HCP Terraform or
# Terraform Enterprise policy set they check every azuread_directory_role_assignment and
# azuread_app_role_assignment in a plan, whichever module or resource block it comes from.
policy {
  required_providers {
    azuread = {
      source  = "hashicorp/azuread"
      version = ">= 3.0.0, < 4.0.0"
    }
  }
}

resource_policy "azuread_directory_role_assignment" "global_administrator_not_standing" {
  enforcement_level = "advisory"

  enforce {
    # The template id of Global Administrator, the same in every tenant.
    condition     = core::lower(attrs.role_id) != "62e90394-69f5-4237-9190-012177145e10"
    error_message = "This role_id is Global Administrator, held all the time. Make a user or group eligible instead with azuread_directory_role_eligibility_schedule_request, and give a service principal a narrower role. Ignore this for a break-glass account, which has to hold the role permanently."
  }
}

resource_policy "azuread_app_role_assignment" "role_assignment_no_escalating_graph_permission" {
  enforcement_level = "advisory"

  locals {
    # Application permissions of Microsoft Graph, whose ids are the same in every tenant.
    escalating_permissions = [
      "1bfefb4e-e0b5-418b-a88f-73c46d2cc8e9", # Application.ReadWrite.All
      "06b708a9-e830-4db3-a914-8e69da51d44f", # AppRoleAssignment.ReadWrite.All
      "19dbc75e-c2e2-444c-a770-ec69d8559fc7", # Directory.ReadWrite.All
      "9e3f62cf-ca93-4989-b6ce-bf83c28f9fe8", # RoleManagement.ReadWrite.Directory
    ]
  }

  enforce {
    condition     = core::contains(local.escalating_permissions, core::lower(attrs.app_role_id)) == false
    error_message = "This app_role_id is Application.ReadWrite.All, AppRoleAssignment.ReadWrite.All, Directory.ReadWrite.All or RoleManagement.ReadWrite.Directory. Grant a narrower permission, because an app can use any of these to gain more access than it was given. Ignore this if the grant is deliberate."
  }
}
