# Lab 5: Federated Governance with Horizon Catalog

**Time:** 10 minutes. **Account:** main. **Roles:** `WS_DATA_GOVERNOR`, `WS_RISK_PROVIDER`, `WS_FINANCE_CONSUMER`.

**After this lab you can say:**
- "The governance team sets the standard and checks it automatically; domains keep ownership of their products."
- "I can trace a number in Financial Exposure back to the SAP source through lineage, and see who is using my product."
- "Access is governed and reversible: a denied query and a revoke both behave as the contract says."

---

> ### Architecture decision: who governs what in a data mesh?
>
> | Governance team (central) | Domains (federated) |
> | --- | --- |
> | Defines the standard: tags, contract template, quality checks, naming | Applies it to the products it owns |
> | Checks it **automatically** across all products (`CHECK_ALL_PRODUCTS`) | Fixes its own findings |
> | Sees lineage and usage across the company | Decides who may access its products, approves and revokes |
> | Owns platform tools (publish, approve, check) | Uses them without waiting for central IT |
>
> **Rule of thumb:** standards central, ownership local. If the governance team starts approving access requests, it has taken ownership back.

---

## Part A: The automated standard check (3 minutes)

```sql
USE SECONDARY ROLES NONE;
USE ROLE WS_DATA_GOVERNOR;
USE WAREHOUSE WS_DM_WH;
CALL WS_DM_GOVERNANCE.STANDARDS.CHECK_ALL_PRODUCTS();
```

**Expected:** one row per `DP_*` product in the company, each `9 of 9 pass ... COMPLIANT`. The `QUALITY` column shows each product's latest results; Open Purchase Orders shows `2 of 3 met`, the lead-time breach from Lab 1, visible to the governor without anyone reporting it.

The governor did not build any of these products and cannot change them. It can see that they meet the standard, and which ones do not. In production this sweep runs on a schedule (a task) and alerts the owners.

## Part B: Lineage from the number to the source (3 minutes)

```sql
USE ROLE ACCOUNTADMIN;
SELECT DISTANCE, SOURCE_OBJECT_DOMAIN,
       SOURCE_OBJECT_DATABASE || '.' || SOURCE_OBJECT_SCHEMA || '.' || SOURCE_OBJECT_NAME AS SOURCE,
       TARGET_OBJECT_NAME AS FEEDS
FROM TABLE(SNOWFLAKE.CORE.GET_LINEAGE('WS_DM_FINANCE.GOLD.DP_FINANCIAL_EXPOSURE_V1', 'TABLE', 'UPSTREAM', 5))
ORDER BY DISTANCE, SOURCE;
```

**Expected path:** distance 1, the three listings → distance 2, the three gold dynamic tables → distance 3, the silver views → distance 4, the SAP snapshot tables `s4custom_purchase_orders` and `s4custom_vendors` and the GNN risk scores. The 13.33% is traceable to the SAP data product, across three domains and their listings.

In Snowsight: **Catalog**, then **Database Explorer**, then `WS_DM_FINANCE`, `GOLD`, `DP_FINANCIAL_EXPOSURE_V1`, then the **Lineage** tab.

## Part C: Who is using my product? (1 minute)

```sql
USE ROLE ACCOUNTADMIN;
SELECT ROLE_NAME, COUNT(*) AS QUERIES, MAX(START_TIME) AS LAST_USED
FROM TABLE(WS_DM_ADMIN.INFORMATION_SCHEMA.QUERY_HISTORY(RESULT_LIMIT => 5000))
WHERE QUERY_TEXT ILIKE '%DP_SUPPLIER_RISK_V1%' AND QUERY_TYPE = 'SELECT' AND EXECUTION_STATUS = 'SUCCESS'
GROUP BY 1 ORDER BY 2 DESC;
```

You see Finance among the consumers of Supplier Risk. In production use `SNOWFLAKE.ACCOUNT_USAGE.ACCESS_HISTORY` (up to 3 hours latency) and, for listings, the provider's **Analytics** in Provider Studio.

## Part D: Revoke, and see what breaks (3 minutes)

Risk decides that Finance should no longer use Supplier Risk:

```sql
USE SECONDARY ROLES NONE;
USE ROLE WS_RISK_PROVIDER;
CALL WS_DM_GOVERNANCE.STANDARDS.SET_ORG_LISTING_ACCESS('DP_SUPPLIER_RISK_V1', 'WS_FINANCE_CONSUMER', FALSE);
CALL SYSTEM$WAIT(60);

USE ROLE WS_FINANCE_CONSUMER;
SELECT COUNT(*) FROM WS_DM_FINANCE.GOLD.DP_FINANCIAL_EXPOSURE_V1;
```

**Expected error:** `Failure during expansion of view 'DP_FINANCIAL_EXPOSURE_V1': Listing ORGDATACLOUD$INTERNAL$DP_SUPPLIER_RISK_V1 does not exist or not authorized.`

The revoke worked immediately, and it shows a real consequence: Finance's own product depends on Risk's. That dependency was visible in lineage (Part B) before anyone revoked anything.

Restore access, then resume Finance's quality check, which Snowflake suspended while the view was broken:

```sql
USE ROLE WS_RISK_PROVIDER;
CALL WS_DM_GOVERNANCE.STANDARDS.SET_ORG_LISTING_ACCESS('DP_SUPPLIER_RISK_V1', 'WS_FINANCE_CONSUMER', TRUE);
CALL SYSTEM$WAIT(60);

USE ROLE WS_FINANCE_CONSUMER;
SELECT COUNT(*) FROM WS_DM_FINANCE.GOLD.DP_FINANCIAL_EXPOSURE_V1;   -- 25
ALTER VIEW WS_DM_FINANCE.GOLD.DP_FINANCIAL_EXPOSURE_V1
  MODIFY DATA METRIC FUNCTION SNOWFLAKE.CORE.DUPLICATE_COUNT ON (VENDOR_ID) RESUME;
ALTER VIEW WS_DM_FINANCE.GOLD.DP_FINANCIAL_EXPOSURE_V1
  MODIFY DATA METRIC FUNCTION SNOWFLAKE.CORE.NULL_COUNT ON (RISK_CATEGORY) RESUME;
USE ROLE ACCOUNTADMIN;
USE SECONDARY ROLES ALL;
```

**Progress check:** row `L5` of `sql/validation/lab_progress_check.sql` shows **PASS** (every product compliant again).

---

> ### SAP example: governance across SAP and Snowflake
>
> SAP governs SAP data at the source: authorisations, data protection and the SAP BDC catalog. Horizon Catalog governs what domains build on Snowflake. In a mesh the two meet at the boundary: lineage runs from Financial Exposure back to the SAP BDC data product, so an auditor can follow a number to its system of record, and a change in the SAP data product shows its downstream impact.
>
> Keep the split clear: SAP owns the source product, the Snowflake domain owns the derived product, and the enterprise governance team owns the standard both must meet.
