# ---------------------------------------------------------------------------
# tf_mod_azuread_access_package_catalog — outputs
#
# Primary output is `object_id` — the universal key for azuread resources.
# For catalogs the object ID and the Terraform resource `id` are identical;
# `catalog_id` is emitted under that name for clear wiring into
# tf_mod_azuread_access_package (which consumes `catalog_id`).
# ---------------------------------------------------------------------------

output "object_id" {
 description = "The object ID of the access package catalog in Azure AD. Primary key for downstream wiring."
 value = azuread_access_package_catalog.this.id
}

output "catalog_id" {
 description = "The catalog ID — consumed by tf_mod_azuread_access_package (catalog_id) and azuread_access_package_resource_catalog_association (catalog_id). Identical to object_id."
 value = azuread_access_package_catalog.this.id
}

output "display_name" {
 description = "The display name of the access package catalog."
 value = azuread_access_package_catalog.this.display_name
}

output "externally_visible" {
 description = "Whether access packages in this catalog can be requested by users outside the tenant."
 value = azuread_access_package_catalog.this.externally_visible
}

output "published" {
 description = "Whether the access packages in this catalog are available for management and assignment."
 value = azuread_access_package_catalog.this.published
}

output "role_assignment_ids" {
 description = "Map of role assignment key (including synthesized \"owner__<oid>\" keys) to the catalog role assignment ID."
 value = { for k, ra in azuread_access_package_catalog_role_assignment.role_assignments: k => ra.id }
}

output "role_assignment_principal_ids" {
 description = "Map of role assignment key to the principal object ID that was granted the role."
 value = { for k, ra in azuread_access_package_catalog_role_assignment.role_assignments: k => ra.principal_object_id }
}

output "owner_principal_ids" {
 description = "List of principal object IDs granted the built-in Catalog owner role via the owners variable."
 value = var.owners
}
