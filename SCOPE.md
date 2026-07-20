# SCOPE — terraform-azuread-access-package-catalog

## Design intent
Manages an Azure AD Entitlement Management access package catalog and its catalog role assignments. The primary resource is azuread_access_package_catalog — a container for access packages and associated resources.

## In scope
- `azuread_access_package_catalog`
- `azuread_access_package_catalog_role_assignment`

### Data sources used
- `data.azuread_access_package_catalog_role` — resolves a built-in catalog role
  display name ("Catalog owner" / "Catalog reader") to its object ID. Instantiated
  with `for_each` over the distinct role display names referenced by `owners` and
  `role_assignments`.

> `data.azuread_access_package_catalog` (look-up of an existing catalog) is NOT
> used — this module *creates* the catalog rather than reading one.

## Out of scope / consumed by ID
- Principals (`azuread_user`, `azuread_group`, `azuread_service_principal`) — consumed
  by object ID via `owners` / `role_assignments[*].principal_object_id`; never created here.
- Access packages, resource associations, and assignment policies — owned by
  `terraform-azuread-access-package`; they consume this module's `catalog_id`.

## Consumes
| Input | Type | Source module |
|---|---|---|
| `owners[*]` | string (object ID) | `terraform-azuread-user.object_id`, `terraform-azuread-group.object_id`, `terraform-azuread-service-principal.object_id` |
| `role_assignments[*].principal_object_id` | string | `terraform-azuread-user.object_id`, `terraform-azuread-group.object_id`, `terraform-azuread-service-principal.object_id` |
| `role_assignments[*].role_id` | string (optional) | object ID of a catalog role (else resolved from `role_display_name`) |

## Graph API permissions required
- `EntitlementManagement.ReadWrite.All` — create/manage the catalog (`azuread_access_package_catalog`) and its catalog role assignments (application role for the Terraform SP). This single grant satisfies the whole module.
- `Directory.ReadWrite.All` — an accepted alternative for the catalog role assignment resource only (the provider lists it as an OR with `EntitlementManagement.ReadWrite.All`).
- `EntitlementManagement.Read.All` (or `Directory.Read.All`) — read access used by `data.azuread_access_package_catalog_role`; already covered by `EntitlementManagement.ReadWrite.All`.

> The minimal grant for the whole module is a single application role: **`EntitlementManagement.ReadWrite.All`** (with admin consent).

## Emits
| Output | Description | Consumed by |
|---|---|---|
| `object_id` | Object ID of `azuread_access_package_catalog` (primary key) | role assignments, downstream wiring |
| `catalog_id` | Same value as `object_id`, named for wiring clarity | `terraform-azuread-access-package` (catalog_id), `azuread_access_package_resource_catalog_association` (catalog_id) |
| `display_name` | Catalog display name | logging / audit |
| `externally_visible` | Whether external users can request packages | audit / governance review |
| `published` | Whether packages are available for management | audit |
| `role_assignment_ids` | Map: assignment key → assignment ID (incl. `owner__<oid>` keys) | audit, targeted destroy |
| `role_assignment_principal_ids` | Map: assignment key → granted principal object ID | audit |
| `owner_principal_ids` | List of principal object IDs granted Catalog owner | audit |

## Provider gotchas
- **Catalog-first ordering:** the catalog must exist before any access package references it — author/apply this module before `terraform-azuread-access-package`.
- **Role resolution:** catalog role assignments take `role_id` (an object ID). Built-in roles are resolved by display name through `data.azuread_access_package_catalog_role`. The built-in catalog-scoped roles are **Catalog owner** (`ae79f266-94d4-4dab-b730-feca7e132178`), **Catalog reader** (`44272f93-9762-48e8-af59-1b5351b1d6b3`), **Access package manager** (`7f480852-ebdc-47d4-87de-0d8498384a83`), and **Access package assignment manager** (`e2182095-804a-4656-ae11-64734e9b7ae5`).
- **Everything is ForceNew:** `catalog_id`, `principal_object_id`, and `role_id` on the role assignment are all immutable — changing any of them destroys and recreates the assignment.
- **`description` is required** by the provider (unusual — most "description" fields are optional).
- **External visibility:** `externally_visible` controls whether B2B guests / connected organizations can request packages in this catalog. Defaults to `false`.
- **Licensing:** Entitlement Management requires **Microsoft Entra ID P2** (or the Governance add-on). Without it, `apply` fails at the Graph layer.
- **Deletion guard:** a catalog cannot be deleted while it still contains access packages or resource associations — destroy dependents first.
- **Replication delay:** allow time after catalog creation before assigning roles or wiring dependent modules; Graph is eventually consistent.

## Design decisions
- **Composite boundary:** the catalog (keystone `this`) and its role assignments are grouped because the assignments are meaningless without the catalog and share its lifecycle — but access packages/resources are a separate, larger lifecycle and live in `terraform-azuread-access-package`.
- **`owners` → Catalog owner role assignments:** the `azuread_access_package_catalog` resource has no `owners` argument; catalog ownership *is* a catalog role. `owners` is sugar that synthesizes "Catalog owner" assignments (keyed `owner__<oid>`) so callers get familiar owner semantics without hand-writing role assignments. The Terraform SP should be listed here so it retains rights to manage the catalog's contents.
- **Single rendering path:** `owners` and explicit `role_assignments` are merged into one `for_each` map so there is exactly one role-assignment resource and one role-resolution data source.
- **`for_each` key:** caller-supplied stable string (resource address only); chosen so adding/removing one assignment never churns the others (which a `count` index would).
- **Role-by-name resolution:** a `for_each` data source over the *distinct* referenced role names resolves each role's object ID once, keeping the assignment renderer total via `coalesce(role_id, data-lookup)`.
- **No sensitive outputs:** this module manages no credentials — catalog IDs and principal IDs are not secrets, so nothing is marked `sensitive`.
