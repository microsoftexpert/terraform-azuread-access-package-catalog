# ---------------------------------------------------------------------------
# tf_mod_azuread_access_package_catalog — resource graph
#
# azuread_access_package_catalog.this (keystone)
# azuread_access_package_catalog_role_assignment.role_assignments (for_each child)
# data.azuread_access_package_catalog_role.this (role name -> object_id)
#
# `owners` are folded into the same role-assignment collection as "Catalog owner"
# grants, so there is a single rendering path for all catalog role assignments.
# ---------------------------------------------------------------------------

locals {
 # Each owner object ID becomes a "Catalog owner" role assignment. Keys are
 # namespaced ("owner__<oid>") so they never collide with caller-supplied
 # role_assignments keys.
 owner_assignments = {
 for oid in var.owners: "owner__${oid}" => {
 principal_object_id = oid
 role_display_name = "Catalog owner"
 role_id = null
 }
 }

 # The full set of catalog role assignments this module manages.
 all_role_assignments = merge(var.role_assignments, local.owner_assignments)

 # Distinct catalog role display names that still need resolving to an object ID
 # (i.e. those entries that supplied a name rather than a pre-resolved role_id).
 role_display_names = toset([
 for ra in values(local.all_role_assignments): ra.role_display_name
 if try(ra.role_display_name, null) != null && try(ra.role_id, null) == null
 ])
}

# Resolve each referenced built-in catalog role (e.g. "Catalog owner",
# "Catalog reader") to its object ID once, then reuse across assignments.
data "azuread_access_package_catalog_role" "this" {
 for_each = local.role_display_names

 display_name = each.value
}

resource "azuread_access_package_catalog" "this" {
 display_name = var.display_name
 description = var.description
 externally_visible = var.externally_visible
 published = var.published

 dynamic "timeouts" {
 for_each = length(keys(var.timeouts)) > 0 ? [var.timeouts]: []
 content {
 create = try(timeouts.value.create, null)
 read = try(timeouts.value.read, null)
 update = try(timeouts.value.update, null)
 delete = try(timeouts.value.delete, null)
 }
 }
}

resource "azuread_access_package_catalog_role_assignment" "role_assignments" {
 for_each = local.all_role_assignments

 catalog_id = azuread_access_package_catalog.this.id
 principal_object_id = each.value.principal_object_id
 role_id = coalesce(try(each.value.role_id, null),
 try(data.azuread_access_package_catalog_role.this[each.value.role_display_name].object_id, null))
}
