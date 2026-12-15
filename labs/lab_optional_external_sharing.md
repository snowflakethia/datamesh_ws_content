# Optional lab: External Sharing (main account to partner account)

**Time:** 15 minutes, after the session or while the instructor demos it. **Accounts:** main (provider) and partner (consumer, another organisation). **Prerequisite:** Lab 1, and `snowsight/02_setup_partner.sql` run in the partner account.

**After this lab you can say:**
- "I share externally when a partner needs governed access to live data. A private listing is not the same as publishing publicly."
- "Crossing the organisation boundary adds legal, usage-rights and cost questions, including SAP usage rights for SAP-sourced data."
- "If the partner needs only the answer and not the rows, that is a clean room, not a share."

---

> ### Architecture decision: how does a product cross the organisation boundary?
>
> | Option | Audience | Discoverable | Use when |
> | --- | --- | --- | --- |
> | **Direct share** | Named accounts | No | Quick, technical, between two known accounts in the same region |
> | **Private listing** | Named accounts | Only to them | A partner needs the product with a description, terms and usage metrics; works across regions with auto-fulfillment |
> | **Public Marketplace listing** | Any eligible Snowflake customer | Yes | You are offering a product commercially or publicly (not possible from a trial account) |
> | **Data clean room** | Collaborators | By invitation | The partner needs only the *results* of agreed analyses, not the rows |
>
> **Today:** a logistics partner plans deliveries and needs live open orders with delivery dates. It is one known partner, it needs rows, and it should see a described product: a **private listing**.
>
> **Before you share SAP-sourced data outside your company**, check the SAP agreement and BDC Connect usage rights. The contract records it in `governance.sap_usage_rights`.

---

## Part A: Provider (main account, 6 minutes)

1. Open `labs/lab_optional_external_sharing_solution.sql` in your Git workspace.
2. Replace `<PARTNER_ORG>.<PARTNER_ACCOUNT>` with your partner identifier (row `P04` of the partner setup, for example `LCOAEVD.YL64429`).
3. Run **Part A**. It creates a separate share, `DP_OPEN_PURCHASE_ORDERS_V1_EXT_SHARE` (a share can back only one listing), and a private listing `DP_OPEN_PURCHASE_ORDERS_V1_PARTNER` targeted at your partner account.

**Expected:** `Created and published private listing DP_OPEN_PURCHASE_ORDERS_V1_PARTNER for <your partner>`, then `PUBLISHED | ... | EXTERNAL`.

In Snowsight (role **WS_PROCUREMENT_PROVIDER**): **Marketplace**, then **Provider Studio**, then **Listings** shows the private listing; **Data sharing**, then **External sharing**, then **Shared by your account** shows the share.

## Part B: Consumer (partner account, 6 minutes)

1. Sign in to the **partner** account. Role **ACCOUNTADMIN**.
2. Go to **Data sharing**, then **External sharing**, then **Shared with you**. Open **Open Purchase Orders v1 (logistics partner)** and select **Get**. Name the database **`WS_DM_FROM_SUPPLIER`** and grant it to **WS_DM_PARTNER_ROLE**.
3. In a SQL file in the partner account:

```sql
USE SECONDARY ROLES NONE;
USE ROLE WS_DM_PARTNER_ROLE;
USE WAREHOUSE WS_DM_PARTNER_WH;
SELECT COUNT(*) AS OPEN_ORDERS, SUM(QUANTITY) AS UNITS
FROM WS_DM_FROM_SUPPLIER.GOLD.DP_OPEN_PURCHASE_ORDERS_V1;       -- 35 orders, 135572 units
SHOW SCHEMAS IN DATABASE WS_DM_FROM_SUPPLIER;                    -- GOLD and INFORMATION_SCHEMA only
```

The partner sees exactly the secure view: no dynamic table, no silver, no SAP tables. The data is live: if Procurement's product refreshes, the partner sees it without any file transfer.

## Part C: Stop sharing (main account, 2 minutes)

```sql
USE ROLE WS_PROCUREMENT_PROVIDER;
ALTER LISTING DP_OPEN_PURCHASE_ORDERS_V1_PARTNER UNPUBLISH;   -- no NEW consumer can get it
```

Run the partner query again: **it still works**. Unpublishing only stops new consumers; a partner who already mounted the product keeps access. To cut off an existing consumer, remove them from the listing or drop it:

```sql
DROP LISTING DP_OPEN_PURCHASE_ORDERS_V1_PARTNER;              -- existing consumers lose access
```

Run the partner query once more. **Expected:** `Shared database is no longer available for use`. (Revoking the view from the share, or removing the account from the listing targets, has the same effect.) The provider stays in control after sharing, but "unpublish" is not "revoke".

**Progress check:** row `LX` of `sql/validation/lab_progress_check.sql` shows **PASS** while the listing is published.

---

> ### SAP example: a supplier portal, without the portal
>
> Today a manufacturer often sends open orders to logistics partners as nightly files or through a supplier portal fed from SAP. With a private listing the partner queries the live product, the provider decides which columns it sees, and revoking access is one statement (`DROP LISTING`, or removing the partner from the targets; unpublishing alone only stops new consumers).
>
> What does not change is the legal question: purchase orders are SAP-sourced and commercially sensitive. Check the SAP agreement before sharing; if the partner only needs to know *which deliveries are at risk*, consider sharing an aggregate product, or a clean room, instead of order lines.
