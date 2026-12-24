policytest {
  targets = ["azuread_role_assignment.policy.hcl"]
}

# Directory Readers, the role in the README. The module has no default role.
resource "azuread_directory_role_assignment" "directory_readers" {
  attrs = {
    role_id = "88d8e3e3-8f55-4a1e-953a-9b9898b8876b"
  }
}

resource "azuread_directory_role_assignment" "global_administrator" {
  expect_failure = true
  attrs = {
    role_id = "62e90394-69f5-4237-9190-012177145e10"
  }
}

# An id in capital letters is the same role.
resource "azuread_directory_role_assignment" "global_administrator_in_capitals" {
  expect_failure = true
  attrs = {
    role_id = "62E90394-69F5-4237-9190-012177145E10"
  }
}

# ServiceHealth.Read.All, the permission in the complete example. The module has no default permission.
resource "azuread_app_role_assignment" "service_health_read" {
  attrs = {
    app_role_id = "79c261e0-fe76-4144-aad5-bdc68fbe4037"
  }
}

# An app role of an API that is not Microsoft Graph.
resource "azuread_app_role_assignment" "another_api" {
  attrs = {
    app_role_id = "00000000-0000-0000-0000-000000000000"
  }
}

resource "azuread_app_role_assignment" "application_read_write_all" {
  expect_failure = true
  attrs = {
    app_role_id = "1bfefb4e-e0b5-418b-a88f-73c46d2cc8e9"
  }
}

resource "azuread_app_role_assignment" "app_role_assignment_read_write_all" {
  expect_failure = true
  attrs = {
    app_role_id = "06b708a9-e830-4db3-a914-8e69da51d44f"
  }
}

resource "azuread_app_role_assignment" "directory_read_write_all" {
  expect_failure = true
  attrs = {
    app_role_id = "19dbc75e-c2e2-444c-a770-ec69d8559fc7"
  }
}

resource "azuread_app_role_assignment" "role_management_read_write_directory" {
  expect_failure = true
  attrs = {
    app_role_id = "9e3f62cf-ca93-4989-b6ce-bf83c28f9fe8"
  }
}

resource "azuread_app_role_assignment" "role_management_in_capitals" {
  expect_failure = true
  attrs = {
    app_role_id = "9E3F62CF-CA93-4989-B6CE-BF83C28F9FE8"
  }
}
