# ---------------------------------------------------------------------------
# tf_mod_azuread_access_package_catalog — input variables
#
# Composite module managing an Azure AD Entitlement Management access package
# catalog (the keystone `this`) and its catalog role assignments (a `for_each`
# child collection). Tenant-scoped — there is no `resource_group_name`.
# ---------------------------------------------------------------------------

variable "display_name" {
 description = "The display name of the access package catalog. Shown in the Entra admin center under Identity Governance › Catalogs."
 type = string

 validation {
 condition = length(trimspace(var.display_name)) > 0
 error_message = "display_name must be a non-empty string."
 }
}

variable "description" {
 description = "The description of the access package catalog. REQUIRED by the provider — describe the catalog's purpose (e.g. the application or business unit it groups resources for)."
 type = string

 validation {
 condition = length(trimspace(var.description)) > 0
 error_message = "description must be a non-empty string — the azuread provider requires a catalog description."
 }
}

variable "externally_visible" {
 description = <<EOT
Whether the access packages in this catalog can be requested by users outside the
tenant (B2B guests / connected organizations). Defaults to `false` — the
secure-by-default choice. Set to `true` only when this catalog is intended to
publish access packages to external users.
EOT
 type = bool
 default = false
}

variable "published" {
 description = <<EOT
Whether the access packages in this catalog are available for management and
assignment. Defaults to `true` so a freshly-created catalog is immediately usable.
Set to `false` to stage a catalog before exposing its access packages.
EOT
 type = bool
 default = true
}

variable "owners" {
 description = <<EOT
List of principal object IDs (Users, Groups, or Service Principals) to grant the
built-in **Catalog owner** role on this catalog. Each entry is synthesized into an
`azuread_access_package_catalog_role_assignment` with the "Catalog owner" role
resolved via `data.azuread_access_package_catalog_role`.

Defaults to `[]`. NOTE: the Terraform service principal SHOULD be included here
(pass its object_id) — without Catalog owner rights it cannot create or manage the
access packages and resource associations that live inside this catalog, and
subsequent applies of dependent modules will fail with 403 errors.

["<principal-object-id>", "<principal-object-id>",...]
EOT
 type = list(string)
 default = []
}

variable "role_assignments" {
 description = <<EOT
Map of catalog role assignments to create, keyed by a caller-supplied stable
string (the key is only used as the Terraform resource address — choose something
meaningful and immutable, e.g. "reader-helpdesk").

Each entry assigns one built-in catalog role to one principal. Specify the role by
EITHER `role_display_name` (resolved to an object ID via
`data.azuread_access_package_catalog_role`) OR `role_id` (a pre-resolved object ID)
— exactly one of the two must be set.

The built-in catalog-scoped roles are: "Catalog owner", "Catalog reader",
"Access package manager", and "Access package assignment manager".

{
 "<stable-key>" = {
 principal_object_id = string # object ID of a User, Group, or Service Principal
 role_display_name = optional(string) # one of the four built-in catalog roles — resolved to object ID
 role_id = optional(string) # object ID of the catalog role (takes precedence if set)
 }
}

NOTE: All three identity fields force replacement when changed (the provider marks
catalog_id, principal_object_id, and role_id as ForceNew). To grant Catalog owner,
prefer the dedicated `owners` variable.
EOT
 type = map(object({
 principal_object_id = string
 role_display_name = optional(string)
 role_id = optional(string)
 }))
 default = {}

 validation {
 condition = alltrue([
 for k, ra in var.role_assignments:
 (try(ra.role_id, null) != null) != (try(ra.role_display_name, null) != null)
 ])
 error_message = "Each role_assignments entry must set exactly one of role_id or role_display_name."
 }

 validation {
 condition = alltrue([
 for k, ra in var.role_assignments:
 try(ra.role_display_name, null) == null ? true: contains([
 "Catalog owner",
 "Catalog reader",
 "Access package manager",
 "Access package assignment manager",
 ], ra.role_display_name)
 ])
 error_message = "role_display_name must be one of the built-in catalog roles: \"Catalog owner\", \"Catalog reader\", \"Access package manager\", or \"Access package assignment manager\"."
 }
}

variable "timeouts" {
 description = "Optional Terraform operation timeouts for the access package catalog (e.g. \"5m\")."
 type = object({
 create = optional(string)
 read = optional(string)
 update = optional(string)
 delete = optional(string)
 })
 default = {}
}
