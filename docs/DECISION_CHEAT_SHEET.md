# Decision cheat sheet: data products and data mesh on Snowflake

One page to take back to your team. Each decision rule names the lab that taught it.

## 1. When to create a data product (Lab 1)

**Rule:** create a product when all three are true: a **named owner**, a **consumer outside the domain**, a **reuse case**. Otherwise keep a gold table.

| Before publishing, the owner answers | Recorded in |
| --- | --- |
| Business purpose, grain, owner, freshness | Secure view comment |
| Data dictionary | Column comments |
| Owner, domain, lifecycle | Tags `DATA_OWNER`, `DATA_DOMAIN`, `PRODUCT_STATUS` |
| Who to ask | Steward contact |
| Quality | Data metric functions with expectations (report failures, do not hide them) |
| Semantics | Contract text now; a semantic view in Part 2 |

Interface = a versioned **secure view** `DP_<NAME>_V<n>` over gold. Never share silver or bronze.

## 2. How to serve it (Lab 2)

| Consumer | Serve with |
| --- | --- |
| One known team, same account, short-lived | Role grant on the secure view |
| Anyone in the organisation should find it | **Organisational listing** (Internal Marketplace): one share per listing |

Discovery and access are separate settings. Default: everyone discovers, the owner's domain has access, others request and the owner approves.

## 3. When to share internally or externally (Lab 2, External Sharing)

| Need | Use |
| --- | --- |
| Inside the organisation | Organisational listing |
| One known external partner needs the rows | **Private listing** (not public) |
| Offer to the market | Public Marketplace listing (Provider Studio; not from trial accounts) |
| Partner needs only agreed answers, not rows | **Data clean room** |

Crossing the organisation boundary adds legal, usage-rights and cost questions. For SAP-sourced data, check the SAP agreement and BDC Connect usage rights first.

## 4. How to consume (Lab 3, Lab 4, External Sharing)

| Source | Consume with |
| --- | --- |
| Listing in your own account | Its locator `ORGDATACLOUD$INTERNAL$<LISTING>`: live, no copy |
| Listing from another account | Mount it as a database |
| External product | Snowflake Marketplace (**Get**); manage commercial terms in Consumer Hub |
| Build or buy? | Acquire when someone else maintains it better; build when it is your business data |

A consumer becomes a producer the moment its output is reused: then it makes the same commitments (Finance and `DP_FINANCIAL_EXPOSURE_V1`).

## 5. Which tools help (Labs 0, 5, 6)

| Principle | Snowflake capability | You saw it in |
| --- | --- | --- |
| Domain-oriented ownership | Database per domain, owning role, ownership privilege | Lab 0 |
| Data as a product | Secure views, dynamic tables, data metric functions, contacts, tags | Lab 1 |
| Self-service platform | Internal sharing and Internal Marketplace, listings, Git workspaces, Cortex Code | Labs 2, 3, 6 |
| Federated computational governance | Horizon Catalog: tags, lineage, access history, standard checks as code | Lab 5 |

**Governance rule of thumb:** standards central, ownership local. The governance team sets and checks the standard; domains own, approve and revoke.

## The checkpoint

Finance measured that **13.33%** of open purchase order value (4,939,484.84 of 37,057,350.34) sits with HIGH or CRITICAL risk suppliers, using only published products and with no access to Procurement's SAP tables.

## Bridge to Part 2

`DP_FINANCIAL_EXPOSURE_V1` counts **open** orders; the legacy report `VW_SUPPLIER_RISK` counts **all** orders. Both are "order value". Publishing data is not the same as agreeing what it means. That is Part 2: Semantic Models and Semantic Views.
