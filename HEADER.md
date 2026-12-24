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

# Terraform Azure AD Role Assignment

Manage Microsoft Entra (Azure AD) directory roles: activate built-in roles, define custom
directory roles, and assign either to users, groups or service principals, with optional scoping.
The companion to
[terraform-azuread-service-principal](https://github.com/libre-devops/terraform-azuread-service-principal)
for the directory-RBAC side of identity.

[![CI](https://github.com/libre-devops/terraform-azuread-role-assignment/actions/workflows/ci.yml/badge.svg)](https://github.com/libre-devops/terraform-azuread-role-assignment/actions/workflows/ci.yml)
[![Release](https://img.shields.io/github/v/release/libre-devops/terraform-azuread-role-assignment?sort=semver&label=release)](https://github.com/libre-devops/terraform-azuread-role-assignment/releases/latest)
[![Terraform Registry](https://img.shields.io/badge/registry-libre--devops-7B42BC?logo=terraform&logoColor=white)](https://registry.terraform.io/namespaces/libre-devops)
[![License](https://img.shields.io/github/license/libre-devops/terraform-azuread-role-assignment)](./LICENSE)

---

## Usage

```hcl
module "role_assignment" {
  source  = "libre-devops/role-assignment/azuread"
  version = "~> 4.0"

  activated_directory_roles = {
    reader = { display_name = "Directory Readers" }
  }

  role_assignments = {
    ci-reader = {
      directory_role_key  = "reader"
      principal_object_id = "00000000-0000-0000-0000-000000000000" # a user, group or SP object id
    }
  }
}
```

## Role references

A role assignment points at its role in exactly one of three ways:

- `directory_role_key` - a key from `activated_directory_roles` (assigns a built-in role by its template id)
- `custom_role_key` - a key from `custom_directory_roles` (assigns a custom role by its object id)
- `role_id` - a raw template id (built-in) or object id (custom), for roles managed elsewhere

## Eligible assignments (PIM)

`role_eligibilities` makes a principal **eligible** for a role rather than giving it the role: it
holds nothing until it activates the role, under the role's PIM settings. It references the role the
same three ways, and the request carries a justification:

```hcl
module "role_assignment" {
  source  = "libre-devops/role-assignment/azuread"
  version = "~> 4.3"

  role_eligibilities = {
    platform-on-call = {
      role_id             = "62e90394-69f5-4237-9190-012177145e10" # Global Administrator
      principal_object_id = "00000000-0000-0000-0000-000000000000" # a role-assignable group
      justification       = "Platform on-call rota"
    }
  }

  break_glass_principal_object_ids = ["11111111-1111-1111-1111-111111111111"]
}
```

Set what activating takes (duration, MFA or an authentication context, approval) with
[terraform-msgraph-entra-pim-role-settings](https://github.com/libre-devops/terraform-msgraph-entra-pim-role-settings):
the `azuread` provider cannot set PIM policy for directory roles.

**Break-glass accounts stay out of PIM.** Name them in `break_glass_principal_object_ids` and the
plan refuses to make any of them eligible for a role: they must hold Global Administrator as a
permanent active assignment, so they work when PIM, MFA or conditional access does not. A warning
also says when none of them is given Global Administrator in the same call (ignore it if another
stack assigns it).

## Graph application permission grants (the managed-identity shape)

`graph_app_role_grants` grants Microsoft Graph **application** permissions (admin consent) to
EXISTING principals, which is the shape managed identities need: a Logic App, Function App,
automation, or VM identity doing app-only Graph has no app registration of its own, so the
`service-principal` module's in-call grants cannot reach it and directory roles are the wrong tool.
Permissions are written as names and resolved against the tenant's Graph service principal:

```hcl
module "graph_grants" {
  source  = "libre-devops/role-assignment/azuread"
  version = "~> 4.2"

  graph_app_role_grants = {
    "logic-app-mi" = {
      principal_object_id = module.logic_app_workflow.identities["logic-ldo-uks-prd-001"].principal_id
      role_names          = ["ServiceMessage.Read.All", "Tasks.ReadWrite.All"]
    }
  }
}
```

A check block flags escalation-capable permissions (`Directory.ReadWrite.All`,
`RoleManagement.ReadWrite.Directory`, `Application.ReadWrite.All`, `AppRoleAssignment.ReadWrite.All`;
the set is caller-extendable) so a privileged grant is always a visible decision, never a quiet one.

## Required permissions

Managing directory roles (activation, custom roles and assignments) needs the running principal to
hold Microsoft Graph `RoleManagement.ReadWrite.Directory`, that is the **Privileged Role
Administrator** directory role. `graph_app_role_grants` additionally needs
`AppRoleAssignment.ReadWrite.All` (each grant IS tenant-wide admin consent), and `role_eligibilities`
`RoleEligibilitySchedule.ReadWrite.Directory`, which the Privileged Role Administrator role covers. A check block flags any
attempt to touch Global Administrator so it is never assigned by accident.

## Examples

- [`examples/minimal`](./examples/minimal) - the smallest valid call: one custom directory role.
- [`examples/complete`](./examples/complete) - activate built-in roles, create a custom role, assign both to a group and make the group eligible for another; plus a user-assigned managed identity granted a benign Graph application permission by name through `graph_app_role_grants`.

## Terraform policy

[`policies`](./policies) holds [Terraform policies](https://developer.hashicorp.com/terraform/policy) for
the resources this module manages. In an HCP Terraform or Terraform Enterprise policy set they check
every plan, whichever module or resource block a resource comes from.

| Policy | Resource | What it asks for |
|--------|----------|------------------|
| `global_administrator_not_standing` | `azuread_directory_role_assignment` | This `role_id` is Global Administrator, held all the time. Make a user or group eligible instead with `azuread_directory_role_eligibility_schedule_request`, and give a service principal a narrower role. Ignore this for a break-glass account, which has to hold the role permanently. |
| `role_assignment_no_escalating_graph_permission` | `azuread_app_role_assignment` | This `app_role_id` is Application.ReadWrite.All, AppRoleAssignment.ReadWrite.All, Directory.ReadWrite.All or RoleManagement.ReadWrite.Directory. Grant a narrower permission, because an app can use any of these to gain more access than it was given. Ignore this if the grant is deliberate. |

They warn and never stop a run, and the module works the same without them. To use them, copy the
folder at a release tag into the repository behind your policy set, and raise `enforcement_level` on
the ones that should stop a run. They need Terraform 1.17 or later. `just policy` checks them with
[`tfpolicy`](https://developer.hashicorp.com/terraform/policy/install), and the
[Terraform policy standards](https://libredevops.org/docs/documents/terraform-policy-standards) say how
they are written.
