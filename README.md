# 🚀 Azure AD **Access Package Catalog** Terraform Module

> **Provisions an Entra ID Entitlement Management access package catalog and delegates its administration through catalog role assignments** — secure-by-default external visibility, an `owners` convenience for Catalog owner grants, and a single typed `for_each` collection for every role assignment. Built for azuread **v3.x**.

![Terraform](https://img.shields.io/badge/Terraform-%3E%3D1.12-7B42BC)
![azuread](https://img.shields.io/badge/azuread-3.x-0078D4)
![module](https://img.shields.io/badge/module-v1.0.0-1F6FEB)
![type](https://img.shields.io/badge/type-composite-8957E5)
![resources](https://img.shields.io/badge/resources-2-2E7D32)

---

## 🧩 Overview

This module creates and governs an **access package catalog** — the container that holds access packages and their resources within Microsoft Entra Identity Governance.

- 📦 Creates one **`azuread_access_package_catalog`** (the keystone `this`).
- 👑 Grants **Catalog owner** to every principal in `owners` (the recommended way to delegate ownership — including to the Terraform service principal itself).
- 🧑‍⚖️ Creates arbitrary **catalog role assignments** (`Catalog owner`, `Catalog reader`, `Access package manager`, `Access package assignment manager`) from a typed `map(object)`.
- 🔎 Resolves built-in role display names to object IDs automatically via `data.azuread_access_package_catalog_role`.
- 🔐 Defaults to **not externally visible** — guests cannot request packages from this catalog unless you opt in.

> 💡 **Why it matters:** the catalog is the root of every entitlement-management deployment. Getting its ownership and delegation right — *and ensuring the Terraform SP keeps Catalog owner rights* — is what lets every downstream `terraform-azuread-access-package` apply succeed instead of failing with a 403.

---

## ❤️ Support this project

If these Terraform modules have been helpful to you or your organization, I'd appreciate your support in any of the following ways:

- ⭐ **Star this repository** to help others discover this Terraform module.
- 🤝 **Connect with me on LinkedIn:** [linkedin.com/in/microsoftexpert](https://www.linkedin.com/in/microsoftexpert)
- ☕ **Buy me a coffee:** [buymeacoffee.com/microsoftexpert](https://buymeacoffee.com/microsoftexpert)

Whether it's a star, a professional connection, or a coffee, every gesture helps keep these modules actively maintained and continually improving. Thank you for being part of the community!

---

## 🗺️ Where this fits in the family

```mermaid
flowchart LR
 user["terraform-azuread-user"]
 group["terraform-azuread-group"]
 sp["terraform-azuread-service-principal"]
 cat["terraform-azuread-access-package-catalog"]
 ap["terraform-azuread-access-package"]
 assoc["azuread_access_package_resource_catalog_association"]

 user -->|"object_id → owners / role_assignments"| cat
 group -->|"object_id"| cat
 sp -->|"object_id"| cat
 cat -->|"catalog_id"| ap
 cat -->|"catalog_id"| assoc

 style cat fill:#8957E5,color:#fff
```

The catalog is created **first** — `terraform-azuread-access-package` and any resource-catalog associations consume its `catalog_id`. Principals (users, groups, service principals) flow in by `object_id` as owners or role-assignment principals.

---

## 🧬 What this module builds

```mermaid
flowchart TD
 owners["var.owners (synthesized Catalog owner grants)"]
 ra["var.role_assignments"]
 merge["local.all_role_assignments (merged map)"]
 roledata["data.azuread_access_package_catalog_role.this (for_each over distinct role names)"]
 this["azuread_access_package_catalog.this"]
 assign["azuread_access_package_catalog_role_assignment.role_assignments (for_each)"]

 owners --> merge
 ra --> merge
 merge --> assign
 roledata -->|"object_id"| assign
 this -->|"id = catalog_id"| assign

 style this fill:#8957E5,color:#fff
 style assign fill:#2E7D32,color:#fff
```

**Resource inventory:**

- **`azuread_access_package_catalog.this`** — the keystone catalog (one per module call).
- **`azuread_access_package_catalog_role_assignment.role_assignments`** — `for_each` child collection; one assignment per merged map entry (explicit `role_assignments` + synthesized `owners`).
- **`data.azuread_access_package_catalog_role.this`** — `for_each` lookup resolving each distinct referenced role display name to its object ID.

> `owners` and `role_assignments` are merged into a single map so there is exactly **one** role-assignment resource and **one** role-resolution data source — a single rendering path.

---

## ✅ Provider / Versions

```hcl
terraform {
  required_version = ">= 1.12.0"
  required_providers {
    azuread = {
      source  = "hashicorp/azuread"
      version = ">= 2.0, < 4.0"
    }
  }
}
```

- **Terraform:** `>= 1.12.0`
- **azuread:** `>= 2.0, < 4.0` (validated against **v3.9.0**)
- The module declares the provider **requirement only** — it configures no `provider "azuread" {}` block, so it composes cleanly under any root configuration.

---

## 🔑 Graph API Permissions Required

The Terraform service principal must hold the following **application** permissions (with admin consent granted) before `apply` will succeed.

| Permission | Type | Required for |
|---|---|---|
| `EntitlementManagement.ReadWrite.All` | Application | Creating/managing the catalog **and** its catalog role assignments — the single grant that covers the whole module |
| `Directory.ReadWrite.All` | Application | Accepted alternative for the **catalog role assignment** resource only (provider lists it as an OR) |
| `EntitlementManagement.Read.All` | Application | Read used by `data.azuread_access_package_catalog_role` (already covered by `ReadWrite.All`) |
| `Directory.Read.All` | Application | Accepted alternative for the role-lookup data source |

> ⚠️ **Admin consent required.** `EntitlementManagement.ReadWrite.All` is an admin-consent-only application role — grant it once in the Entra admin center for the Terraform SP.
> ⚠️ **Entra ID P2 / Governance licensing required.** Entitlement Management needs **Microsoft Entra ID P2** (or a Microsoft Entra ID Governance / EMS E5) subscription. Without it, every Graph call fails with *access denied*. A freshly renewed license can take up to **8 hours** to become effective.

---

## 📁 Module Structure

```
terraform-azuread-access-package-catalog/
├── providers.tf # Terraform & azuread version pins (no provider block)
├── variables.tf # Typed inputs: display_name, description, owners, role_assignments, …
├── main.tf # catalog (this) + role_assignments (for_each) + role lookup data source
├── outputs.tf # object_id, catalog_id, role assignment maps, …
├── SCOPE.md # Cross-module contract + Graph API permissions
└── README.md # This file
```

---

## ⚙️ Quick Start

```hcl
module "finance_catalog" {
  source = "git::https://github.com/microsoftexpert/terraform-azuread-access-package-catalog?ref=v1.0.0"

  display_name = "Finance — Loan Origination"
  description  = "Access packages for the loan origination application and its resources."

  # Always include the Terraform SP so it retains Catalog owner rights.
  owners = [data.azuread_client_config.current.object_id]
}
```

---

## 🔌 Cross-Module Contract

### Consumes

| Input | Type | Source |
|---|---|---|
| `owners[*]` | string (object ID) | `terraform-azuread-user.object_id`, `terraform-azuread-group.object_id`, `terraform-azuread-service-principal.object_id` |
| `role_assignments[*].principal_object_id` | string | `terraform-azuread-user.object_id`, `terraform-azuread-group.object_id`, `terraform-azuread-service-principal.object_id` |
| `role_assignments[*].role_id` | string (optional) | object ID of a catalog role (else resolved from `role_display_name`) |

### Emits

| Output | Description | Consumed by |
|---|---|---|
| `object_id` | Catalog object ID (**primary key**) | downstream wiring, audit |
| `catalog_id` | Same value as `object_id`, named for clarity | `terraform-azuread-access-package` (`catalog_id`), `azuread_access_package_resource_catalog_association` (`catalog_id`) |
| `display_name` | Catalog display name | logging / audit |
| `externally_visible` | Whether external users can request packages | governance review |
| `published` | Whether packages are available for management | audit |
| `role_assignment_ids` | Map: key → assignment ID | audit, targeted destroy |
| `role_assignment_principal_ids` | Map: key → granted principal object ID | audit |
| `owner_principal_ids` | List of Catalog owner principal IDs | audit |

> 🔓 **No output is `sensitive`** — this module manages no credentials. Catalog IDs and principal IDs are not secrets.

---

## 📚 Example Library

<details>
<summary><strong>1 · Minimal</b> — smallest call that creates a real catalog</summary>

```hcl
module "catalog" {
  source = "git::https://github.com/microsoftexpert/terraform-azuread-access-package-catalog?ref=v1.0.0"

  display_name = "Project Atlas"
  description  = "Resources for Project Atlas collaborators."
}
```
Both `display_name` and `description` are **required** by the provider.
</details>

<details>
<summary><strong>2 · With explicit owners (always include the Terraform SP)</strong></summary>

```hcl
data "azuread_client_config" "current" {}

module "catalog" {
  source = "git::https://github.com/microsoftexpert/terraform-azuread-access-package-catalog?ref=v1.0.0"

  display_name = "HR Onboarding"
  description  = "Access packages for HR onboarding workflows."

  owners = [
    data.azuread_client_config.current.object_id, # ← the Terraform SP — keep management rights
    module.hr_admins_group.object_id,             # a human-owned admin group
  ]
}
```

> ⚠️ **Why the SP must be an owner:** `EntitlementManagement.ReadWrite.All` lets the SP create the catalog, but managing the **access packages and resources inside it** requires the SP to be a **Catalog owner** of that specific catalog. Omit it and the next `terraform-azuread-access-package` apply fails with 403. Each `owners` entry becomes a synthesized `azuread_access_package_catalog_role_assignment` keyed `owner__<object_id>`.
</details>

<details>
<summary><strong>3 · Catalog reader delegation</strong></summary>

```hcl
module "catalog" {
  source = "git::https://github.com/microsoftexpert/terraform-azuread-access-package-catalog?ref=v1.0.0"

  display_name = "Audit — Read Only"
  description  = "Read-only catalog for the audit team."

  role_assignments = {
    "reader-audit" = {
      principal_object_id = module.audit_group.object_id
      role_display_name   = "Catalog reader"
    }
  }
}
```
</details>

<details>
<summary><strong>4 · Access package manager delegation</strong></summary>

```hcl
module "catalog" {
  source = "git::https://github.com/microsoftexpert/terraform-azuread-access-package-catalog?ref=v1.0.0"

  display_name = "Marketing Campaigns"
  description  = "Catalog delegated to the marketing project lead."

  role_assignments = {
    "apmgr-mktg-lead" = {
      principal_object_id = module.mktg_lead_user.object_id
      role_display_name   = "Access package manager"
    }
  }
}
```
The four built-in catalog roles are `Catalog owner`, `Catalog reader`, `Access package manager`, and `Access package assignment manager`.
</details>

<details>
<summary><strong>5 · Assignment manager (manage assignments only)</strong></summary>

```hcl
module "catalog" {
  source = "git::https://github.com/microsoftexpert/terraform-azuread-access-package-catalog?ref=v1.0.0"

  display_name = "Helpdesk Access"
  description  = "Helpdesk can grant/revoke but not edit packages."

  role_assignments = {
    "assign-helpdesk" = {
      principal_object_id = module.helpdesk_group.object_id
      role_display_name   = "Access package assignment manager"
    }
  }
}
```
</details>

<details>
<summary><strong>6 · Pre-resolved role_id (skip the data lookup)</strong></summary>

```hcl
data "azuread_access_package_catalog_role" "reader" {
  display_name = "Catalog reader"
}

module "catalog" {
  source = "git::https://github.com/microsoftexpert/terraform-azuread-access-package-catalog?ref=v1.0.0"

  display_name = "Shared Services"
  description  = "Catalog with a pre-resolved reader role."

  role_assignments = {
    "reader-shared" = {
      principal_object_id = module.svcdesk_group.object_id
      role_id             = data.azuread_access_package_catalog_role.reader.object_id
    }
  }
}
```
Supply **exactly one** of `role_display_name` or `role_id` per entry — the type validation enforces this.
</details>

<details>
<summary><strong>7 · Externally visible (B2B / connected organizations)</strong></summary>

```hcl
module "catalog" {
  source = "git::https://github.com/microsoftexpert/terraform-azuread-access-package-catalog?ref=v1.0.0"

  display_name       = "Partner Collaboration"
  description        = "Catalog whose packages external partners may request."
  externally_visible = true # opt in — default is false

  owners = [data.azuread_client_config.current.object_id]
}
```

> ⚠️ `externally_visible = true` only controls whether external users can **self-service request** packages from this catalog. Each access package still needs a policy allowing connected-organization requests. It does not affect administrator direct assignments.
</details>

<details>
<summary><strong>8 · Staged / unpublished catalog</strong></summary>

```hcl
module "catalog" {
  source = "git::https://github.com/microsoftexpert/terraform-azuread-access-package-catalog?ref=v1.0.0"

  display_name = "Q3 Rollout (staging)"
  description  = "Catalog being staged before its packages go live."
  published    = false # default is true
}
```
Set `published = false` to build out access packages before exposing them.
</details>

<details>
<summary><strong>9 · Custom timeouts</strong></summary>

```hcl
module "catalog" {
  source = "git::https://github.com/microsoftexpert/terraform-azuread-access-package-catalog?ref=v1.0.0"

  display_name = "Slow Tenant Catalog"
  description  = "Catalog in a tenant with slow Graph replication."

  timeouts = {
    create = "10m"
    delete = "10m"
  }
}
```
</details>

<details>
<summary><strong>10 · Production-ready (-compliant)</strong></summary>

```hcl
data "azuread_client_config" "current" {}

module "loan_origination_catalog" {
  source = "git::https://github.com/microsoftexpert/terraform-azuread-access-package-catalog?ref=v1.0.0"

  display_name       = "Loan Origination — Production"
  description        = "Governed access to loan-origination apps, groups, and SharePoint sites."
  externally_visible = false # internal members only
  published          = true

  owners = [
    data.azuread_client_config.current.object_id, # Terraform SP
    module.identity_governance_admins.object_id,  # human owner group
  ]

  role_assignments = {
    "apmgr-lending-lead" = {
      principal_object_id = module.lending_lead.object_id
      role_display_name   = "Access package manager"
    }
    "reader-internal-audit" = {
      principal_object_id = module.internal_audit_group.object_id
      role_display_name   = "Catalog reader"
    }
  }
}
```
</details>

<details>
<summary><strong>11 · Hardened (most restrictive)</strong></summary>

```hcl
data "azuread_client_config" "current" {}

module "restricted_catalog" {
  source = "git::https://github.com/microsoftexpert/terraform-azuread-access-package-catalog?ref=v1.0.0"

  display_name       = "Privileged Access — Restricted"
  description        = "Tightly governed catalog; no external visibility, ownership limited to the SP and one admin group."
  externally_visible = false # no external requests
  published          = true

  # Only the SP and a single break-glass-capable admin group own the catalog.
  owners = [
    data.azuread_client_config.current.object_id,
    module.privileged_governance_admins.object_id,
  ]

  # Read-only visibility for the security team; no package managers.
  role_assignments = {
    "reader-secops" = {
      principal_object_id = module.secops_group.object_id
      role_display_name   = "Catalog reader"
    }
  }
}
```
</details>

<details>
<summary><strong>12 · <code>for_each</code> at scale — driving a collection from a map(object)</strong></summary>

```hcl
locals {
  catalog_roles = {
    "apmgr-team-a"   = { principal_object_id = module.team_a_lead.object_id, role_display_name = "Access package manager" }
    "apmgr-team-b"   = { principal_object_id = module.team_b_lead.object_id, role_display_name = "Access package manager" }
    "reader-audit"   = { principal_object_id = module.audit_group.object_id, role_display_name = "Catalog reader" }
    "assign-support" = { principal_object_id = module.support_group.object_id, role_display_name = "Access package assignment manager" }
  }
}

module "catalog" {
  source = "git::https://github.com/microsoftexpert/terraform-azuread-access-package-catalog?ref=v1.0.0"

  display_name = "Shared Platform"
  description  = "Multi-team platform catalog."

  owners           = [data.azuread_client_config.current.object_id]
  role_assignments = local.catalog_roles
}
```

> 🔑 **Stable keys matter.** The map key is the Terraform resource address. Keys like `"apmgr-team-a"` (role + principal intent) stay stable as the collection grows. **Renaming a key destroys and recreates** that assignment — and since `principal_object_id` and `role_id` are `ForceNew` anyway, the assignment is replaced rather than updated.
</details>

<details>
<summary><strong>13 · Reading the keyed outputs back</strong></summary>

```hcl
output "catalog_id" {
  value = module.catalog.catalog_id
}

# Map of assignment key → assignment ID, including synthesized owner__<oid> keys.
output "role_assignment_ids" {
  value = module.catalog.role_assignment_ids
}

output "reader_assignment_id" {
  value = module.catalog.role_assignment_ids["reader-audit"]
}
```
</details>

<details>
<summary><strong>14 · End-to-end composition (mandatory)</b> — upstream → catalog → downstream</summary>

```hcl
data "azuread_client_config" "current" {}

# ── Upstream: principals to own / read the catalog ───────────────────────────
module "governance_admins" {
  source       = "git::https://github.com/microsoftexpert/terraform-azuread-group?ref=v1.0.0"
  display_name = "ig-admins"
}

module "audit_team" {
  source       = "git::https://github.com/microsoftexpert/terraform-azuread-group?ref=v1.0.0"
  display_name = "internal-audit"
}

# ── This module: the catalog + delegation ────────────────────────────────────
module "catalog" {
  source = "git::https://github.com/microsoftexpert/terraform-azuread-access-package-catalog?ref=v1.0.0"

  display_name = "Lending Platform"
  description  = "Catalog for lending-platform access packages."

  owners = [
    data.azuread_client_config.current.object_id, # Terraform SP keeps Catalog owner
    module.governance_admins.object_id,
  ]

  role_assignments = {
    "reader-audit" = {
      principal_object_id = module.audit_team.object_id
      role_display_name   = "Catalog reader"
    }
  }
}

# ── Downstream: an access package created inside this catalog ─────────────────
module "lending_access_package" {
  source = "git::https://github.com/microsoftexpert/terraform-azuread-access-package?ref=v1.0.0"

  display_name = "Loan Officer Access"
  description  = "Bundle for loan officers."
  catalog_id   = module.catalog.catalog_id # ← the wire-up
}
```
</details>

---

## 📥 Inputs

<details>
<summary><strong>Full input schemas</strong></summary>

| Name | Type | Default | Required |
|---|---|:---:|:---:|
| `display_name` | `string` | — | ✅ |
| `description` | `string` | — | ✅ |
| `externally_visible` | `bool` | `false` | |
| `published` | `bool` | `true` | |
| `owners` | `list(string)` | `[]` | |
| `role_assignments` | `map(object({...}))` | `{}` | |
| `timeouts` | `object({...})` | `{}` | |

```hcl
variable "owners" {
  type    = list(string)
  default = []
  # Principal object IDs granted the built-in "Catalog owner" role.
  # NOTE: include the Terraform SP's object_id.
}

variable "role_assignments" {
  type = map(object({
    principal_object_id = string           # User, Group, or Service Principal object ID
    role_display_name   = optional(string) # one of the four built-in catalog roles
    role_id             = optional(string) # object ID of the catalog role (takes precedence)
  }))
  default = {}
  # Validation: exactly one of role_display_name / role_id per entry.
  # role_display_name ∈ { "Catalog owner", "Catalog reader",
  # "Access package manager", "Access package assignment manager" }
}

variable "timeouts" {
  type = object({
    create = optional(string)
    read   = optional(string)
    update = optional(string)
    delete = optional(string)
  })
  default = {}
}
```
</details>

---

## 🧾 Outputs

| Output | Type | Description | Sensitive |
|---|---|---|:---:|
| `object_id` | `string` | Catalog object ID (primary key) | — |
| `catalog_id` | `string` | Same value as `object_id`, named for `access_package` wiring | — |
| `display_name` | `string` | Catalog display name | — |
| `externally_visible` | `bool` | Whether external users can request packages | — |
| `published` | `bool` | Whether packages are available for management | — |
| `role_assignment_ids` | `map(string)` | Key → assignment ID (incl. `owner__<oid>` keys) | — |
| `role_assignment_principal_ids` | `map(string)` | Key → granted principal object ID | — |
| `owner_principal_ids` | `list(string)` | Principal IDs granted Catalog owner | — |

> 🔓 **No write-only / sensitive outputs** — this module handles no credentials.

---

## 🧠 Architecture Notes

### The `for_each` over `map(object)` pattern
- Child role assignments are driven by **`for_each`**, never `count` — so adding or removing one assignment never re-indexes (and churns) the others.
- The **map key is the Terraform resource address**. Choose meaningful, immutable keys (e.g. `"reader-audit"`). **Renaming a key is a destroy + recreate** of that single assignment.
- `owners` are folded in as synthesized entries keyed **`owner__<object_id>`**, namespaced so they can never collide with caller keys, then `merge`d with `role_assignments` into `local.all_role_assignments`.
- Distinct referenced role names are resolved **once** through a `for_each` data source; the renderer stays total via `coalesce(role_id, data-lookup-object_id)`.

### `nonsensitive` — when you'd need it
This module's `role_assignments`/`owners` are **not** sensitive, so `for_each` iterates them directly. If you ever wire principal IDs in from a *sensitive* upstream value, Terraform refuses to `for_each` over a sensitive map. In that case wrap the **keys/structure** (never the secret payload) with `nonsensitive` — e.g. `for_each = nonsensitive(var.some_sensitive_map)` — only when you are certain the keys themselves carry no secret. Here it is unnecessary.

### Owner assignment requirements
- Creating the catalog needs the application role **`EntitlementManagement.ReadWrite.All`**. Managing the *contents* of a specific catalog (access packages, resources) additionally requires the SP to be a **Catalog owner** of that catalog — which is exactly what listing the SP in `owners` does.
- **`Application.ReadWrite.OwnedBy` is not sufficient** for entitlement management — that scope governs app/SP objects the SP owns, not Identity Governance. Use the tenant-wide `EntitlementManagement.ReadWrite.All` (admin consent) rather than an `*.OwnedBy` variant; there is no OwnedBy-style scope for catalogs.

---

## 🧱 Design Principles

- **One keystone, named `this`** — `azuread_access_package_catalog.this`; child collections are named by role.
- **Type is the contract** — deeply-typed `map(object)`, `optional` defaults, and `validation {}` for the closed role set and the exactly-one-of rule.
- **Secure by default** — `externally_visible = false`; the caller must opt in to external requests.
- **Single rendering path** — owners and explicit assignments converge into one resource + one data source.
- **Tenant-scoped** — no `resource_group_name`; the primary output is `object_id`.

---

## 🚀 Runbook

```powershell
cd C:\GitHubCode\newazureadmodules\terraform-azuread-access-package-catalog
terraform init -backend=false
terraform validate
terraform fmt -check
```

> ℹ️ **No `plan` / `apply` offline.** azuread modules require live tenant credentials (tenant_id, client_id, client_secret/cert). The offline gate above confirms structural correctness; `plan`/`apply` run against a non-production tenant with the Graph permissions above.

Clean up before commit:

```powershell
Remove-Item -Recurse -Force.terraform
Remove-Item.terraform.lock.hcl
```

---

## 🧪 Testing

- `terraform validate` and `terraform fmt -check` must pass with zero diffs (✅ verified for this module).
- Live testing: apply against a non-production tenant with a Terraform SP holding `EntitlementManagement.ReadWrite.All`, then confirm the catalog and its **Roles and administrators** entries in the Entra admin center under **ID Governance › Catalogs**.

---

## 💬 Example Output

```text
module.catalog.object_id = "0f1e2d3c-4b5a-6978-8a9b-0c1d2e3f4a5b"
module.catalog.catalog_id = "0f1e2d3c-4b5a-6978-8a9b-0c1d2e3f4a5b"
module.catalog.display_name = "Lending Platform"
module.catalog.externally_visible = false
module.catalog.published = true
module.catalog.role_assignment_ids = {
 "owner__<sp-oid>" = "11111111-..."
 "owner__<admin-oid>" = "22222222-..."
 "reader-audit" = "33333333-..."
}
module.catalog.owner_principal_ids = ["<sp-oid>", "<admin-oid>"]
```

---

## 🔍 Troubleshooting

| Symptom | Likely cause | Fix |
|---|---|---|
| `403` / *insufficient privileges* on catalog create | SP missing `EntitlementManagement.ReadWrite.All` (or consent not granted) | Grant the application role **with admin consent**; wait for propagation |
| *Access denied* configuring entitlement management | Tenant lacks **Entra ID P2 / Governance / EMS E5** | Add the license; a recent renewal can take **up to 8 hours** to apply |
| `403` creating access packages **inside** the catalog (downstream module) | Terraform SP is not a **Catalog owner** of this catalog | Add the SP's `object_id` to `owners` and re-apply this module first |
| `data.azuread_access_package_catalog_role` returns nothing / errors | `role_display_name` typo or unsupported role | Use exactly one of: `Catalog owner`, `Catalog reader`, `Access package manager`, `Access package assignment manager` |
| Plan error: *exactly one of role_id or role_display_name* | An entry set both or neither | Set precisely one per `role_assignments` entry |
| Role assignment shows **replace** on a small edit | `principal_object_id` / `role_id` / `catalog_id` are `ForceNew` | Expected — these are immutable; the assignment is recreated |
| Catalog **delete** fails | Catalog still contains access packages or resource associations | Destroy dependents (`terraform-azuread-access-package`, associations) first |
| Assignment created but not visible immediately | Graph **eventual consistency** / replication delay | Allow 30–60s; raise `timeouts.create` if needed |
| Renaming a `role_assignments` key recreates the assignment | Map key is the resource address | Keep keys stable; treat a rename as a destroy + recreate |

---

## 🔗 Related Docs

- [Create and manage a catalog of resources in entitlement management](https://learn.microsoft.com/entra/id-governance/entitlement-management-catalog-create)
- [Delegation and roles in entitlement management](https://learn.microsoft.com/entra/id-governance/entitlement-management-delegate)
- [Govern access for external users](https://learn.microsoft.com/entra/id-governance/entitlement-management-external-users)
- [Troubleshoot entitlement management](https://learn.microsoft.com/entra/id-governance/entitlement-management-troubleshoot)
- [azuread_access_package_catalog (provider docs)](https://registry.terraform.io/providers/hashicorp/azuread/latest/docs/resources/access_package_catalog)
- [azuread_access_package_catalog_role_assignment (provider docs)](https://registry.terraform.io/providers/hashicorp/azuread/latest/docs/resources/access_package_catalog_role_assignment)
- Sibling module: `terraform-azuread-access-package` · `SCOPE.md` (this folder)

---

> 💙 *"Infrastructure as Code should be standardized, consistent, and secure."*
