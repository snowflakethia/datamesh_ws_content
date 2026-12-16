# Lab 2: Internal Sharing (provider view)

**Time:** 20 minutes. **Account:** main. **Roles:** `WS_PROCUREMENT_PROVIDER`, then `WS_RISK_PROVIDER`.

**After this lab you can say:**
- "Inside one account a role grant is enough for a known consumer; I publish an organisational listing when consumers must be able to find the product themselves."
- "Serving a product means share plus listing. Discovery and access are two separate settings, and the domain owner controls both."

---

> ### Architecture decision: how do I serve this product inside the company?
>
> | Option | Use when | Trade-off |
> | --- | --- | --- |
> | **Role grant** on the secure view | One known consumer team in the same account, short-lived need | Nobody else can find it; the consumer depends on your object names; no request or approval trail |
> | **Organisational listing** (Internal Marketplace) | Consumers should discover the product themselves; several teams or accounts; you want requests and approvals | A share and a listing to maintain (the platform automates both) |
>
> **Discovery** (who can *see* the listing) and **access** (who can *query* it) are set separately. A common pattern: everyone can discover, the owner's own domain has access, everyone else requests.
> **Today:** all three products go to Internal Marketplace. Discovery: all internal accounts. Access: the owning domain (and Risk for Supplier Master). Finance must request.

---

## Part A: See what publishing involves (5 minutes)

Open `sql/listings/dp_open_purchase_orders_v1.sql` in your workspace. It was **generated from the contract** (`contracts/dp_open_purchase_orders_v1.yaml`) by the platform team's tooling, so nothing is retyped. Read it from top to bottom:

| Part | What it does |
| --- | --- |
| `CREATE SHARE ... DP_OPEN_PURCHASE_ORDERS_V1_ORG_SHARE` | A share is the container that a listing distributes. One share per listing (a share can back only one listing) |
| `GRANT ... TO SHARE` | Only the secure view goes in. The dynamic table, silver and bronze stay private |
| `SET TAG ... PRODUCT_STATUS = 'PUBLISHED'` | The lifecycle moves from CANDIDATE to PUBLISHED |
| `PUBLISH_ORG_LISTING` manifest: `discovery` | `all_internal_accounts: true`: anyone in the organisation can find it |
| manifest: `access` | Only `WS_PROCUREMENT_PROVIDER` can query it without asking |
| manifest: `request_approval_type` | Everyone else requests and the owner approves inside Snowflake |
| manifest: `description`, `usage_examples`, `data_dictionary` | The contract, shown to consumers on the listing page |

`PUBLISH_ORG_LISTING` is a platform helper: it fills in your account name and region, then runs `CREATE ORGANIZATION LISTING` (or updates the listing if it exists).

## Part B: Publish the two Procurement products (5 minutes)

In the Git workspace, open each file and select **Run All**. The files switch to the owning role themselves.

1. `sql/listings/dp_supplier_master_v1.sql`. **Expected:** `Created and published organisational listing DP_SUPPLIER_MASTER_V1`
2. `sql/listings/dp_open_purchase_orders_v1.sql`. **Expected:** `Created and published organisational listing DP_OPEN_PURCHASE_ORDERS_V1`

## Part C: Publish the Risk product (2 minutes)

3. `sql/listings/dp_supplier_risk_v1.sql`. **Expected:** `Created and published organisational listing DP_SUPPLIER_RISK_V1`

(Or run `labs/lab2_solution.sql`, which runs all three.)

## Part D: Look at it as the provider (5 minutes)

1. In Snowsight, switch your role to **WS_PROCUREMENT_PROVIDER**.
2. Go to **Data sharing**, then **Internal sharing**, then the **Listings** tab. Your two listings are there with status **Live**.
3. Open **Open Purchase Orders v1**. Check the description, the data dictionary (the column comments from Lab 1), the usage example and **Who can access**.
4. Open the **Requests** tab. It is empty for now; Finance's requests arrive here in Lab 3.

**Checkpoint 2:** in a SQL file:

```sql
USE ROLE ACCOUNTADMIN;
SHOW LISTINGS LIKE 'DP_%';
SELECT "name", "state", "owner", "uniform_listing_locator" FROM TABLE(RESULT_SCAN(LAST_QUERY_ID())) ORDER BY 1;
```

| name | state | owner | uniform_listing_locator |
| --- | --- | --- | --- |
| DP_OPEN_PURCHASE_ORDERS_V1 | PUBLISHED | WS_PROCUREMENT_PROVIDER | ORGDATACLOUD$INTERNAL$DP_OPEN_PURCHASE_ORDERS_V1 |
| DP_SUPPLIER_MASTER_V1 | PUBLISHED | WS_PROCUREMENT_PROVIDER | ORGDATACLOUD$INTERNAL$DP_SUPPLIER_MASTER_V1 |
| DP_SUPPLIER_RISK_V1 | PUBLISHED | WS_RISK_PROVIDER | ORGDATACLOUD$INTERNAL$DP_SUPPLIER_RISK_V1 |

The **uniform listing locator** is how consumers in the same account query a listing, without mounting or copying anything. Row `L2` of `sql/validation/lab_progress_check.sql` must show **PASS**.

## Part E: Discovery is not access (3 minutes)

```sql
USE SECONDARY ROLES NONE;
USE ROLE WS_RISK_PROVIDER;
USE WAREHOUSE WS_DM_WH;
SELECT COUNT(*) FROM ORGDATACLOUD$INTERNAL$DP_SUPPLIER_MASTER_V1.GOLD.DP_SUPPLIER_MASTER_V1;        -- 50: Risk has access
SELECT COUNT(*) FROM ORGDATACLOUD$INTERNAL$DP_OPEN_PURCHASE_ORDERS_V1.GOLD.DP_OPEN_PURCHASE_ORDERS_V1;  -- expect: not authorized
USE ROLE ACCOUNTADMIN;
USE SECONDARY ROLES ALL;
```

Risk can find both listings, but can query only the one whose contract grants it access.

---

> ### SAP example: serving SAP-sourced data inside the company
>
> In SAP terms, a role grant is like giving one team authorisation on a single CDS view: it works, but nobody else knows the view exists. A listing is closer to publishing a data product in the SAP BDC catalog: findable, described, with an owner and an approval step.
>
> For SAP-sourced products, decide **before** publishing whether the consumer may see SAP fields that your SAP agreement restricts. The contract field `governance.sap_usage_rights` records that decision. Inside one company it is rarely a blocker; it matters as soon as the product leaves the organisation (the External Sharing demo).
