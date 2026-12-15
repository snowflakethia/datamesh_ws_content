# Lab 6 prompt: build a data product with Cortex Code

Copy everything between the lines into Cortex Code (Snowsight: the **CoCo** toggle at the top of the navigation, or the CoCo button). Role: **WS_RISK_PROVIDER**.

---

You are helping the Risk Intelligence domain build a new data product in Snowflake. Follow our enterprise data product standard exactly.

Context:
- Use role WS_RISK_PROVIDER, warehouse WS_DM_WH, and run `USE SECONDARY ROLES NONE;` first.
- Inputs (read-only):
  - SAP material master: S4_ZMATERIALS_DP_DELTA_SHARING_V1."s4_zmaterials_dp_srv:v1"."s4custom_materials"
  - SAP bill of materials: S4_ZBILLOFMATERIALS_DP_DELTA_SHARING_V1."s4_zbillofmaterials_dp_srv:v1"."s4custom_billofmaterials"
  - GNN risk scores: WS_DM_RISK.BRONZE.RISK_SCORES_PREDICTIONS (use NODE_TYPE = 'PART'; NODE_ID is the material ID)
  - Keep the lowercase quoted schema and table names exactly as written.

Build the product "Material Risk v1": one row per SAP material, with its description, material group, criticality score, inventory days, how many components it has in the bill of materials, how many bills of materials use it, and its GNN risk score and risk category.

Follow this standard:
1. Silver: a view WS_DM_RISK.SILVER.MATERIAL_RISK_INPUTS that conforms the inputs.
2. Gold: a dynamic table WS_DM_RISK.GOLD.MATERIAL_RISK with TARGET_LAG = '1 day', WAREHOUSE = WS_DM_WH, REFRESH_MODE = FULL.
3. Quality: set DATA_METRIC_SCHEDULE = '5 MINUTE' on the dynamic table and attach at least two data metric functions with expectations: DUPLICATE_COUNT on MATERIAL_ID (VALUE = 0) and NULL_COUNT on RISK_CATEGORY (VALUE = 0).
4. Interface: a SECURE view WS_DM_RISK.GOLD.DP_MATERIAL_RISK_V1 over the dynamic table, with a COMMENT on every column, and a view comment that starts "Data product: Material Risk v1. One row per ..." and names the owner (WS_RISK_PROVIDER) and says it is refreshed daily.
5. Tags on the view: WS_DM_GOVERNANCE.STANDARDS.DATA_DOMAIN = 'RISK', DATA_OWNER = 'WS_RISK_PROVIDER', PRODUCT_STATUS = 'CANDIDATE'.
6. Steward: set CONTACT STEWARD = WS_DM_GOVERNANCE.STANDARDS.RISK_DATA_STEWARD on the view (create it with CREATE CONTACT IF NOT EXISTS ... EMAIL_DISTRIBUTION_LIST = 'risk-data-steward@example.com' if it does not exist).
7. Draft a data contract in YAML for the product using the fields of contracts/data_contract_template.yaml in the workshop repository (business_purpose, ownership, semantics, granularity, schema, quality, freshness, governance, consumption). Show it to me; do not publish a listing.
8. Finally run CALL WS_DM_GOVERNANCE.STANDARDS.CHECK_PRODUCT('WS_DM_RISK.GOLD.DP_MATERIAL_RISK_V1'); and show me the result.

Show me the SQL before you run anything that creates or changes objects.

---
