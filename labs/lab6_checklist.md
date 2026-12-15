# Lab 6 review checklist: is the generated product publishable?

The owner reviews what Cortex Code produced. Each line maps to a field of `contracts/data_contract_template.yaml`; the right-hand column says how to verify it. Do not publish until every line is ticked.

| # | Contract field (template) | Check | How to verify | Automated by `CHECK_PRODUCT` |
| --- | --- | --- | --- | --- |
| 1 | `product.name` | Named `DP_<NAME>_V<n>` | View name is `DP_MATERIAL_RISK_V1` | S1 |
| 2 | `product.object` | Interface is a **secure** view over gold, not the dynamic table itself | `SHOW VIEWS LIKE 'DP_MATERIAL_RISK_V1' IN SCHEMA WS_DM_RISK.GOLD;` → `is_secure = true` | S2 |
| 3 | `product.status` | Tag `PRODUCT_STATUS = 'CANDIDATE'` until published | `SELECT SYSTEM$GET_TAG(...)` | S7 |
| 4 | `business_purpose` | Comment says what business question it answers, in words a business user understands | Read the view comment | (S3, partly) |
| 5 | `ownership.domain`, `ownership.owner_role` | Tags `DATA_DOMAIN = 'RISK'`, `DATA_OWNER = 'WS_RISK_PROVIDER'` | Catalog, Details tab | S5, S6 |
| 6 | `ownership.steward_contact` | Steward contact set | Catalog, Details tab, Assigned contacts | S8 |
| 7 | `semantics` | Terms and measures are defined in the draft contract (plain text) | Read the YAML draft | No (Part 2) |
| 8 | `granularity.grain`, `primary_key` | "One row per SAP material"; MATERIAL_ID is unique | `SELECT COUNT(*), COUNT(DISTINCT MATERIAL_ID) FROM WS_DM_RISK.GOLD.DP_MATERIAL_RISK_V1;` → 26, 26 | S3 |
| 9 | `schema` | Every column has a meaningful comment; no technical or private columns (no embeddings, no phone numbers) | `SHOW COLUMNS IN VIEW WS_DM_RISK.GOLD.DP_MATERIAL_RISK_V1;` | S4 (presence only) |
| 10 | `quality.checks` | At least 2 data metric functions with expectations on the gold table, schedule 5 minutes | Data Quality tab of `MATERIAL_RISK` | S9 |
| 11 | `freshness.target_lag` | Dynamic table `TARGET_LAG = '1 day'`, XSMALL warehouse, `REFRESH_MODE = FULL` | `SHOW DYNAMIC TABLES LIKE 'MATERIAL_RISK' IN SCHEMA WS_DM_RISK.GOLD;` | No |
| 12 | `governance` | Built only from inputs the Risk role may read; no grants added to other roles | Read the generated SQL: no `GRANT ... TO ROLE` | No |
| 13 | `governance.sap_usage_rights` | Draft contract notes that materials and BOM are SAP-sourced | Read the YAML draft | No |
| 14 | `consumption` | Draft contract has an example query; the result makes sense (26 materials, no unrated material) | Run the example query | No |
| 15 | Overall | `CHECK_PRODUCT` returns `COMPLIANT` | `CALL WS_DM_GOVERNANCE.STANDARDS.CHECK_PRODUCT('WS_DM_RISK.GOLD.DP_MATERIAL_RISK_V1');` | S00 |

**If Cortex Code got something wrong:** ask it to fix that one point ("The view is not secure; recreate it as a SECURE VIEW keeping all comments"), then re-run the check. Comparing against `labs/lab6_solution.sql` is allowed.

**What the checklist shows:** half of the standard is checked automatically (S1 to S9); the other half (purpose, semantics, the right columns, usage rights) still needs an owner who understands the business. Self-service does not remove ownership.
