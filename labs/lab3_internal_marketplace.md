# Lab 3: Internal Marketplace (consumer view, then Finance as producer)

**Time:** 20 minutes. **Account:** main. **Roles:** `WS_FINANCE_CONSUMER`, plus the provider roles to approve.

**After this lab you can say:**
- "As a consumer I look in Internal Marketplace first, judge the product by its contract, then request access from its owner."
- "Finance consumed three products and published a fourth. A consumer becomes a producer the moment its output is reused."
- "I reproduced 13.33% using only published products, with no access to Procurement's SAP tables."

---

> ### Architecture decision: how do I consume an internal data product?
>
> | Option | Use when | Avoid when |
> | --- | --- | --- |
> | **Query through the listing locator** (`ORGDATACLOUD$INTERNAL$<LISTING>`) | Same account; you want live data and no copy | Never in the same account; this is the default |
> | **Mount the listing as a database** | The listing comes from another account in your organisation | Same account: Snowflake refuses it (`Self-sharing not supported`) |
> | **Copy into your own table** | You need a frozen snapshot (audit, month-end) | You just want the data: copies go stale and lose lineage |
> | **Ask for a grant on the owner's tables** | Never across domains | Always: it bypasses the contract and couples you to the owner's internals |
>
> **Today:** Finance queries the three listings through their locators and builds its product as a secure view on top. No copy, full lineage.

---

## Part A: Discover and request (6 minutes)

1. Switch your Snowsight role (bottom left, your name, then **Switch role**) to **WS_FINANCE_CONSUMER**.
2. Go to **Catalog**, then **Internal Marketplace**. You see the three products from Lab 2.
3. Open **Supplier Risk v1**. Read it as a consumer would: business purpose, grain, owner, freshness, quality checks, restricted information, usage example. This is the contract.
4. Select **Request access**, add a reason ("Financial exposure to high-risk suppliers"), and submit. Do the same for **Open Purchase Orders v1** and **Supplier Master v1**.

Now try to query before approval. In a SQL file:

```sql
USE SECONDARY ROLES NONE;
USE ROLE WS_FINANCE_CONSUMER;
USE WAREHOUSE WS_DM_WH;
SELECT COUNT(*) FROM ORGDATACLOUD$INTERNAL$DP_SUPPLIER_RISK_V1.GOLD.DP_SUPPLIER_RISK_V1;
```

**Expected error:** `Listing ORGDATACLOUD$INTERNAL$DP_SUPPLIER_RISK_V1 does not exist or not authorized.` Discovery and access are separate.

## Part B: The owners approve (4 minutes)

Switch to **WS_PROCUREMENT_PROVIDER**. Go to **Data sharing**, then **Internal sharing**, then the **Requests** tab. Approve Finance's two requests. Switch to **WS_RISK_PROVIDER** and approve the third.

The same approval in SQL (what `labs/lab3_solution.sql` runs):

```sql
USE ROLE WS_PROCUREMENT_PROVIDER;
CALL WS_DM_GOVERNANCE.STANDARDS.SET_ORG_LISTING_ACCESS('DP_SUPPLIER_MASTER_V1', 'WS_FINANCE_CONSUMER', TRUE);
CALL WS_DM_GOVERNANCE.STANDARDS.SET_ORG_LISTING_ACCESS('DP_OPEN_PURCHASE_ORDERS_V1', 'WS_FINANCE_CONSUMER', TRUE);
USE ROLE WS_RISK_PROVIDER;
CALL WS_DM_GOVERNANCE.STANDARDS.SET_ORG_LISTING_ACCESS('DP_SUPPLIER_RISK_V1', 'WS_FINANCE_CONSUMER', TRUE);
```

Access takes **about a minute** to arrive. If the next query still fails, wait and run it again.

## Part C: Build Financial Exposure (6 minutes)

```sql
USE SECONDARY ROLES NONE;
USE ROLE WS_FINANCE_CONSUMER;
USE WAREHOUSE WS_DM_WH;
SELECT COUNT(*) FROM ORGDATACLOUD$INTERNAL$DP_OPEN_PURCHASE_ORDERS_V1.GOLD.DP_OPEN_PURCHASE_ORDERS_V1;   -- 35
```

Now run **Part C** of `labs/lab3_solution.sql`. It creates `WS_DM_FINANCE.GOLD.DP_FINANCIAL_EXPOSURE_V1`: a secure view over the three listings, one row per supplier with open orders, and then asks the business question.

**Checkpoint 3:**

| EXPOSURE_PCT | EXPOSED_VALUE | EXPOSED_SUPPLIERS | SUPPLIERS |
| --- | --- | --- | --- |
| 13.33 | 4939484.84 | 4 | 25 |

| Risk category | Open orders | Suppliers | Open order value | Share |
| --- | --- | --- | --- | --- |
| CRITICAL | 2 | 1 | 2,218,652.68 | 5.99% |
| HIGH | 4 | 3 | 2,720,832.16 | 7.34% |
| MEDIUM | 29 | 21 | 32,117,865.50 | 86.67% |

Finance got the answer without ever being able to read Procurement's SAP tables or silver views. Try it:

```sql
SELECT COUNT(*) FROM WS_DM_PROCUREMENT.SILVER.PURCHASE_ORDERS;   -- expect: not authorized
```

## Part D: The consumer becomes a producer (4 minutes)

Operations wants the same exposure numbers. Finance now owns a product, so it makes the same commitments as any provider. Run **Part D** of `labs/lab3_solution.sql`:

1. **D1** attaches two quality checks to the view, sets the tags and the Finance steward, and runs `CHECK_PRODUCT`. Expect `COMPLIANT`.
2. **D2** publishes the listing from `sql/listings/dp_financial_exposure_v1.sql` (generated from `contracts/dp_financial_exposure_v1.yaml`).
3. **D3** reads Finance's product as the governor, through Finance's own listing. Expect **13.33**.

Look at Internal Marketplace again: there are now four products, and one of them belongs to the team that was the consumer half an hour ago.

**Progress check:** `sql/validation/lab_progress_check.sql`, rows `L3a`, `L3b` and `L3c` must show **PASS**.

---

> ### SAP example: Finance in an SAP landscape
>
> In a classic SAP landscape, Finance would get a BW query or a Datasphere space with a replicated copy of the purchase orders, and would rebuild the open-order logic itself. Two months later, Procurement's definition and Finance's definition of "open" drift apart.
>
> In the mesh, Finance consumes the **Procurement-owned** open-order product, which carries Procurement's definition and quality commitments, and combines it with **Risk's** scores. Its own product, Financial Exposure, is consumer-aligned: built for a question that no SAP source system answers on its own. That is the typical shape of a Snowflake data product on top of SAP BDC data products.
