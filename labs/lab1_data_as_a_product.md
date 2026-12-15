# Lab 1: Data as a Product

**Time:** 25 minutes. **Account:** main. **Role:** `WS_PROCUREMENT_PROVIDER` (you are the Procurement domain owner).

**After this lab you can say:**
- "I create a data product when a dataset has a named owner, a consumer outside my domain, and a reuse case. Otherwise it stays a gold table."
- "A data product on Snowflake is data plus a contract: owner, grain, keys, measures, freshness and quality, recorded in Horizon Catalog."
- "Quality is a commitment the owner makes and measures with data metric functions, not something central IT checks afterwards."
- "An SAP BDC data product already answers some of the eight questions; my contract only adds what the Snowflake-side product changes."

---

> ### Architecture decision: does this gold table deserve to become a data product?
>
> | Question | If yes | If no |
> | --- | --- | --- |
> | Is there a **named owner** who will answer for it? | Continue | Keep it a gold table; nobody can make promises about it |
> | Is there a **consumer outside the domain**? | Continue | Keep it a gold table; a grant to your own team is enough |
> | Will it be **reused** for more than one question? | Make it a product | A one-off extract or a view for that one report is cheaper |
>
> **All three yes:** publish a versioned product (`DP_<NAME>_V1`) with a contract.
> **Today:** Finance (outside Procurement) needs open order value for exposure, Operations needs it for planning, and Procurement owns it. Three yeses: `OPEN_PURCHASE_ORDERS` becomes `DP_OPEN_PURCHASE_ORDERS_V1`.

---

## The eight questions and where each answer lives

Open `contracts/dp_open_purchase_orders_v1.yaml` in your workspace. That is the contract you are about to implement.

| Question | Contract field | Where it is recorded in Snowflake |
| --- | --- | --- |
| Business purpose | `business_purpose` | View comment, listing description (Lab 2) |
| Ownership | `ownership` | Tags `DATA_OWNER`, `DATA_DOMAIN`, steward contact |
| Semantics | `semantics` | Plain text in Part 1; a semantic view in Part 2 |
| Granularity | `granularity` | View comment ("one row per...") and primary key |
| Quality | `quality` | Data metric functions with expectations |
| Freshness | `freshness` | Dynamic table target lag |
| Governance | `governance` | Listing discovery and access (Lab 2) |
| Consumption | `consumption` | Listing, usage example, locator (Lab 2) |

Create a new SQL file in your workspace and run each step in turn. The complete answer is in `labs/lab1_solution.sql`.

```sql
USE SECONDARY ROLES NONE;          -- see exactly what Procurement can do
USE ROLE WS_PROCUREMENT_PROVIDER;
USE WAREHOUSE WS_DM_WH;
```

## Step 1: Quality first (4 minutes)

Quality results take about 5 minutes to arrive, so attach the checks first. Two system checks and one enterprise check, published by the governance team in `WS_DM_GOVERNANCE.QUALITY`:

```sql
ALTER DYNAMIC TABLE WS_DM_PROCUREMENT.GOLD.OPEN_PURCHASE_ORDERS SET DATA_METRIC_SCHEDULE = '5 MINUTE';

ALTER DYNAMIC TABLE WS_DM_PROCUREMENT.GOLD.OPEN_PURCHASE_ORDERS
  ADD DATA METRIC FUNCTION SNOWFLAKE.CORE.NULL_COUNT ON (VENDOR_ID)
  EXPECTATION every_order_has_a_supplier (VALUE = 0);
ALTER DYNAMIC TABLE WS_DM_PROCUREMENT.GOLD.OPEN_PURCHASE_ORDERS
  ADD DATA METRIC FUNCTION SNOWFLAKE.CORE.DUPLICATE_COUNT ON (PO_ID)
  EXPECTATION po_id_is_unique (VALUE = 0);
ALTER DYNAMIC TABLE WS_DM_PROCUREMENT.GOLD.OPEN_PURCHASE_ORDERS
  ADD DATA METRIC FUNCTION WS_DM_GOVERNANCE.QUALITY.LEAD_TIME_OVER_60_DAYS ON (ORDER_DATE, DELIVERY_DATE)
  EXPECTATION lead_time_within_policy (VALUE = 0);
```

The third check is the enterprise rule "no order with a promised lead time over 60 days". The domain owns the result; the governance team owns the rule.

## Step 2: The interface: a secure view with a data dictionary (6 minutes)

Consumers never see the dynamic table. They see a **secure view** whose name carries the version and whose comments are the data dictionary.

```sql
CREATE OR REPLACE SECURE VIEW WS_DM_PROCUREMENT.GOLD.DP_OPEN_PURCHASE_ORDERS_V1 (
  PO_ID         COMMENT 'Purchase order number (SAP EBELN). Primary key.',
  VENDOR_ID     COMMENT 'Supplier number (SAP LIFNR). Join key to DP_SUPPLIER_MASTER_V1 and DP_SUPPLIER_RISK_V1.',
  MATERIAL_ID   COMMENT 'Material number (SAP MATNR).',
  QUANTITY      COMMENT 'Ordered quantity in the order unit.',
  UNIT_PRICE    COMMENT 'Net price per unit. Illustrative monetary units (the SAP snapshot has no currency).',
  ORDER_VALUE   COMMENT 'QUANTITY x UNIT_PRICE, rounded to 2 decimals. The measure for exposure.',
  ORDER_DATE    COMMENT 'Date the order was placed.',
  DELIVERY_DATE COMMENT 'Promised delivery date.',
  STATUS        COMMENT 'Always OPEN in this product.'
)
COMMENT = 'Data product: Open Purchase Orders v1. One row per open SAP purchase order. Owner: Procurement (WS_PROCUREMENT_PROVIDER). Refreshed daily. Contract: contracts/dp_open_purchase_orders_v1.yaml'
AS SELECT PO_ID, VENDOR_ID, MATERIAL_ID, QUANTITY, UNIT_PRICE, ORDER_VALUE, ORDER_DATE, DELIVERY_DATE, STATUS
   FROM WS_DM_PROCUREMENT.GOLD.OPEN_PURCHASE_ORDERS;
```

> **Why a secure view?** It hides the implementation, it can be shared, and it lets you change the gold table without breaking consumers. When you have to break the interface, you publish `_V2` next to `_V1`.

## Step 3: Ownership and lifecycle (2 minutes)

The governance team defined the tags; you apply them to what you own.

```sql
ALTER VIEW WS_DM_PROCUREMENT.GOLD.DP_OPEN_PURCHASE_ORDERS_V1 SET TAG
  WS_DM_GOVERNANCE.STANDARDS.DATA_DOMAIN    = 'PROCUREMENT',
  WS_DM_GOVERNANCE.STANDARDS.DATA_OWNER     = 'WS_PROCUREMENT_PROVIDER',
  WS_DM_GOVERNANCE.STANDARDS.PRODUCT_STATUS = 'CANDIDATE';
```

## Step 4: Who to ask: a steward contact (2 minutes)

```sql
CREATE CONTACT IF NOT EXISTS WS_DM_GOVERNANCE.STANDARDS.PROCUREMENT_DATA_STEWARD
  EMAIL_DISTRIBUTION_LIST = 'procurement-data-steward@example.com'
  COMMENT = 'Procurement data steward - support for Procurement data products';
ALTER VIEW WS_DM_PROCUREMENT.GOLD.DP_OPEN_PURCHASE_ORDERS_V1
  SET CONTACT STEWARD = WS_DM_GOVERNANCE.STANDARDS.PROCUREMENT_DATA_STEWARD;
```

In Snowsight, open **Catalog**, then **Database Explorer**, then `WS_DM_PROCUREMENT`, `GOLD`, `DP_OPEN_PURCHASE_ORDERS_V1`. The **Details** tab now shows the description, tags and the steward contact; **Columns** shows the data dictionary.

## Step 5: Check the product against the standard (3 minutes)

The governance team publishes the standard as code. Any domain can run it:

```sql
CALL WS_DM_GOVERNANCE.STANDARDS.CHECK_PRODUCT('WS_DM_PROCUREMENT.GOLD.DP_OPEN_PURCHASE_ORDERS_V1');
```

**Checkpoint 1:** `S00 OVERALL ... 9 of 9 pass ... COMPLIANT`.

| Check | What it proves |
| --- | --- |
| S1, S2 | Versioned name; secure view |
| S3, S4 | Description with grain, owner and refresh; every column described |
| S5 to S7 | Owner, domain and status tags |
| S8 | Steward contact |
| S9 | At least two scheduled quality checks |
| S10 | Latest quality results: `PENDING` until the first run, then `2 of 3 met ... WARN` |

## Step 6: See a check fail (3 minutes, after about 5 minutes)

Run `CHECK_PRODUCT` again once five minutes have passed, then look at the details:

```sql
SELECT EXPECTATION_NAME, VALUE, EXPECTATION_VIOLATED, MEASUREMENT_TIME
FROM TABLE(SNOWFLAKE.LOCAL.DATA_QUALITY_MONITORING_EXPECTATION_STATUS(
  REF_ENTITY_NAME => 'WS_DM_PROCUREMENT.GOLD.OPEN_PURCHASE_ORDERS', REF_ENTITY_DOMAIN => 'TABLE'))
ORDER BY MEASUREMENT_TIME DESC LIMIT 3;
```

**Expected:** `LEAD_TIME_WITHIN_POLICY` has value **14** and `EXPECTATION_VIOLATED = TRUE`: 14 open orders break the 60-day policy. The other two pass.

> **The point:** the product is still compliant. It is honest about its quality. A consumer can read the failing check and decide whether it matters for their use. Hiding it would be the real failure. In Snowsight, the **Data Quality** tab of the dynamic table shows the same results.

## Step 7: The other two products (2 minutes)

Run **Part B** of `labs/lab1_solution.sql` (from the line `PART B` to the end). It applies the same pattern to `DP_SUPPLIER_MASTER_V1` (Procurement, phone numbers withheld) and `DP_SUPPLIER_RISK_V1` (Risk). Both checks at the end must show `COMPLIANT`.

You can also confirm your progress at any time with `sql/validation/lab_progress_check.sql`; row `L1` must show **PASS**.

---

> ### SAP example: the same decision for an SAP BDC data product
>
> The purchase order data arrives as the SAP BDC data product `s4_zpurchaseorders_dp`. SAP already answers several of the eight questions: the **business semantics** of an SAP purchase order, its **grain** (one row per order line), its **source ownership** (the SAP Procurement domain) and its **freshness** (the BDC refresh).
>
> Your Snowflake contract adds only what the Snowflake product changes:
> - a **narrower purpose** (open orders only, for exposure), so a new grain and a new name;
> - a **derived measure** (`ORDER_VALUE`) that SAP does not deliver;
> - **your own quality commitments** (the lead-time policy is an enterprise rule, not an SAP one);
> - **who outside the domain may use it**, and the SAP usage-rights caveat for sharing.
>
> If a team only needs the SAP purchase order data product as it is, do not wrap it in a new product. Grant access to the BDC data product itself.
