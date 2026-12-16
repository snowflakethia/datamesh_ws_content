# Lab 4: Snowflake Marketplace and Consumer Hub

**Time:** 15 minutes. **Account:** main. **Role:** ACCOUNTADMIN to get the listing, then `WS_RISK_PROVIDER`.

**After this lab you can say:**
- "I acquire an external data product when someone else already maintains it better than I could build it."
- "Snowflake Marketplace is where I find external products; Consumer Hub is where I manage what I have acquired."

This lab only discovers and mounts an external product. The 13.33% checkpoint does not change.

---

> ### Architecture decision: build, or acquire an external product?
>
> | Acquire from Snowflake Marketplace when | Build it yourself when |
> | --- | --- |
> | Someone else maintains it better and keeps it current (public statistics, sanctions lists, geopolitical risk) | It is your own business data, or a competitive differentiator |
> | The data is live in your account with no pipeline to run | You need a definition no provider offers |
> | The licence (free, paid, trial) fits the use | The terms do not allow your use (check redistribution before you re-share) |
>
> **Today:** Risk Intelligence wants a country-level political stability signal for each supplier country. The World Bank's governance indicators already provide it, free, in **Snowflake Curated Data (Free)**. Acquire, do not build.

---

## Part A: Discover (5 minutes)

1. Switch your role to **ACCOUNTADMIN**.
2. Go to **Marketplace**, then **Snowflake Marketplace**. Search for **Snowflake Curated Data (Free)** (provider: Snowflake Curated Data Products).
3. Read the listing as you read Finance's: provider, description, data dictionary, usage examples, terms. It is free and needs no approval.
4. Select **Get** (if the database is already installed, the button reads **Open** instead). In the dialog, open **Options**, set the database name to **`WS_DM_MKT_PUBLIC_DATA`** (the `WS_DM_` prefix lets the workshop remove it at the end), and grant access to **WS_RISK_PROVIDER**. Select **Get** again.

SQL equivalent (if the Get button is not available):

```sql
USE ROLE ACCOUNTADMIN;
CALL SYSTEM$ACCEPT_LEGAL_TERMS('DATA_EXCHANGE_LISTING', 'GZTSZ290BV255');   -- same as accepting the terms on Get
CREATE DATABASE IF NOT EXISTS WS_DM_MKT_PUBLIC_DATA FROM LISTING 'GZTSZ290BV255';
GRANT IMPORTED PRIVILEGES ON DATABASE WS_DM_MKT_PUBLIC_DATA TO ROLE WS_RISK_PROVIDER;
```

## Part B: Use it (6 minutes)

Risk joins the external data to its supplier countries:

```sql
USE SECONDARY ROLES NONE;
USE ROLE WS_RISK_PROVIDER;
USE WAREHOUSE WS_DM_WH;

WITH latest AS (
  SELECT GEO_ID, VALUE, DATE,
         ROW_NUMBER() OVER (PARTITION BY GEO_ID ORDER BY DATE DESC) AS RN
  FROM WS_DM_MKT_PUBLIC_DATA.PUBLIC_DATA_FREE.WORLD_BANK_TIMESERIES
  WHERE VARIABLE = 'ESG_GOV_WGI_PV.EST'          -- World Bank: Political Stability, approx. -2.5 to +2.5
)
SELECT g.ISO_ALPHA3 AS COUNTRY_CODE, g.GEO_NAME, ROUND(l.VALUE, 2) AS POLITICAL_STABILITY, YEAR(l.DATE) AS YEAR
FROM latest l
JOIN WS_DM_MKT_PUBLIC_DATA.PUBLIC_DATA_FREE.GEOGRAPHY_INDEX g ON g.GEO_ID = l.GEO_ID
WHERE l.RN = 1
  AND g.ISO_ALPHA3 IN (SELECT DISTINCT COUNTRY_CODE
                       FROM ORGDATACLOUD$INTERNAL$DP_SUPPLIER_MASTER_V1.GOLD.DP_SUPPLIER_MASTER_V1)
ORDER BY POLITICAL_STABILITY;
```

**Checkpoint 4:** 9 rows, one per supplier country. The least stable is the Democratic Republic of the Congo (`COD`, about -2.1); the most stable is Japan (`JPN`, about +1.3). Values come from the provider and can change when the World Bank publishes new estimates.

Notice that the query combines an **external product** (Marketplace) with an **internal product** (Supplier Master, through its listing). Neither was copied.

## Part C: Manage it (4 minutes)

1. Go to **Marketplace**, then **Consumer Hub**. The **Your orders** tab lists what this account has acquired; **Private offers** and **Contact sales requests** are where paid and negotiated products are managed. A free product needs nothing here, which is the point: Consumer Hub matters when there is a commercial relationship.
2. Go to **Data sharing**, then **External sharing**, **Shared with you**: the mounted database appears as a product shared with you by a provider outside your organisation.

**Progress check:** row `L4` of `sql/validation/lab_progress_check.sql` shows **PASS**.

> **Backup dataset** (if the first is unavailable in your region): **FEMA National Risk Index** (`GZSTZKU9FH9`), free, natural hazard risk for US locations; 11 of the 50 suppliers are in the USA. Get it as `WS_DM_MKT_BACKUP`.

---

> ### SAP example: external data next to SAP data
>
> SAP Business Data Cloud brings SAP's own data products; it does not bring the World Bank, sanctions lists or a commercial risk provider. On Snowflake those arrive the same way as any other product: as a listing, live, with the provider owning freshness and quality. Risk Intelligence can enrich SAP supplier data with them without a single extraction job.
>
> Before you **re-share** anything built on an external product (for example a Supplier Risk v2 that includes the World Bank score), check the provider's terms. Most free public data allows it; many commercial products do not.
