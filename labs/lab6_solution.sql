-- =============================================================================
-- Lab 6 reference solution - Self-Service Data Platform with Cortex Code
-- =============================================================================
-- What a good answer to labs/lab6_prompt.md looks like. Cortex Code drafts
-- something similar; the owner reviews it with labs/lab6_checklist.md and
-- CHECK_PRODUCT before publishing.
-- Domain: Risk Intelligence. Product: DP_MATERIAL_RISK_V1.
-- Safe to re-run.
-- =============================================================================
USE SECONDARY ROLES NONE;
USE ROLE WS_RISK_PROVIDER;
USE WAREHOUSE WS_DM_WH;

-- 1. Silver: conform the SAP material master, BOM and GNN part scores (private to Risk)
CREATE OR REPLACE VIEW WS_DM_RISK.SILVER.MATERIAL_RISK_INPUTS
  COMMENT = 'Conformed SAP materials with BOM usage and GNN part risk. Private to Risk.'
AS
WITH bom AS (
  SELECT MATERIAL_ID, SUM(COMPONENTS) AS COMPONENTS, SUM(USED_IN) AS USED_IN FROM (
    SELECT PARENT_MATERIAL_ID AS MATERIAL_ID, COUNT(*) AS COMPONENTS, 0 AS USED_IN
    FROM S4_ZBILLOFMATERIALS_DP_DELTA_SHARING_V1."s4_zbillofmaterials_dp_srv:v1"."s4custom_billofmaterials" GROUP BY 1
    UNION ALL
    SELECT CHILD_MATERIAL_ID, 0, COUNT(*)
    FROM S4_ZBILLOFMATERIALS_DP_DELTA_SHARING_V1."s4_zbillofmaterials_dp_srv:v1"."s4custom_billofmaterials" GROUP BY 1)
  GROUP BY 1)
SELECT m.MATERIAL_ID,
       m.DESCRIPTION                           AS MATERIAL_DESCRIPTION,
       m.MATERIAL_GROUP,
       m.CRITICALITY_SCORE::NUMBER(4,2)        AS CRITICALITY_SCORE,
       m.INVENTORY_DAYS::NUMBER(6,0)           AS INVENTORY_DAYS,
       COALESCE(b.COMPONENTS, 0)               AS COMPONENT_COUNT,
       COALESCE(b.USED_IN, 0)                  AS USED_IN_COUNT,
       r.RISK_SCORE::NUMBER(6,4)               AS RISK_SCORE,
       r.RISK_CATEGORY
FROM S4_ZMATERIALS_DP_DELTA_SHARING_V1."s4_zmaterials_dp_srv:v1"."s4custom_materials" m
LEFT JOIN bom b ON b.MATERIAL_ID = m.MATERIAL_ID
LEFT JOIN WS_DM_RISK.BRONZE.RISK_SCORES_PREDICTIONS r ON r.NODE_ID = m.MATERIAL_ID AND r.NODE_TYPE = 'PART';

-- 2. Gold: dynamic table, low credit use
CREATE OR REPLACE DYNAMIC TABLE WS_DM_RISK.GOLD.MATERIAL_RISK
  TARGET_LAG = '1 day' WAREHOUSE = WS_DM_WH REFRESH_MODE = FULL INITIALIZE = ON_CREATE
  COMMENT = 'One row per SAP material with BOM usage and GNN risk. Gold candidate for Material Risk.'
AS SELECT * FROM WS_DM_RISK.SILVER.MATERIAL_RISK_INPUTS;

-- 3. Quality: two checks with expectations (platform rule 4)
ALTER DYNAMIC TABLE WS_DM_RISK.GOLD.MATERIAL_RISK SET DATA_METRIC_SCHEDULE = '5 MINUTE';
ALTER DYNAMIC TABLE WS_DM_RISK.GOLD.MATERIAL_RISK
  ADD DATA METRIC FUNCTION SNOWFLAKE.CORE.DUPLICATE_COUNT ON (MATERIAL_ID) EXPECTATION one_row_per_material (VALUE = 0);
ALTER DYNAMIC TABLE WS_DM_RISK.GOLD.MATERIAL_RISK
  ADD DATA METRIC FUNCTION SNOWFLAKE.CORE.NULL_COUNT ON (RISK_CATEGORY) EXPECTATION every_material_is_rated (VALUE = 0);

-- 4. Interface: secure view with a data dictionary
CREATE OR REPLACE SECURE VIEW WS_DM_RISK.GOLD.DP_MATERIAL_RISK_V1 (
  MATERIAL_ID          COMMENT 'Material number (SAP MATNR). Primary key.',
  MATERIAL_DESCRIPTION COMMENT 'Material description from the SAP material master.',
  MATERIAL_GROUP       COMMENT 'SAP material group (FIN finished, SEMI semi-finished, RAW raw material).',
  CRITICALITY_SCORE    COMMENT 'Business criticality of the material, 0 (low) to 1 (high).',
  INVENTORY_DAYS       COMMENT 'Days of inventory cover.',
  COMPONENT_COUNT      COMMENT 'Number of direct components in its bill of materials.',
  USED_IN_COUNT        COMMENT 'Number of bills of materials that use it as a component.',
  RISK_SCORE           COMMENT 'GNN part risk score, 0 (low) to 1 (high).',
  RISK_CATEGORY        COMMENT 'LOW, MEDIUM, HIGH or CRITICAL, derived from RISK_SCORE.'
)
COMMENT = 'Data product: Material Risk v1. One row per SAP material with its BOM usage, criticality and GNN risk. Owner: Risk Intelligence (WS_RISK_PROVIDER). Refreshed daily.'
AS SELECT MATERIAL_ID, MATERIAL_DESCRIPTION, MATERIAL_GROUP, CRITICALITY_SCORE, INVENTORY_DAYS,
          COMPONENT_COUNT, USED_IN_COUNT, RISK_SCORE, RISK_CATEGORY
   FROM WS_DM_RISK.GOLD.MATERIAL_RISK;

-- 5. Ownership, lifecycle and steward
ALTER VIEW WS_DM_RISK.GOLD.DP_MATERIAL_RISK_V1 SET TAG
  WS_DM_GOVERNANCE.STANDARDS.DATA_DOMAIN    = 'RISK',
  WS_DM_GOVERNANCE.STANDARDS.DATA_OWNER     = 'WS_RISK_PROVIDER',
  WS_DM_GOVERNANCE.STANDARDS.PRODUCT_STATUS = 'CANDIDATE';
CREATE CONTACT IF NOT EXISTS WS_DM_GOVERNANCE.STANDARDS.RISK_DATA_STEWARD
  EMAIL_DISTRIBUTION_LIST = 'risk-data-steward@example.com'
  COMMENT = 'Risk Intelligence data steward - support for Risk data products';
ALTER VIEW WS_DM_RISK.GOLD.DP_MATERIAL_RISK_V1 SET CONTACT STEWARD = WS_DM_GOVERNANCE.STANDARDS.RISK_DATA_STEWARD;

-- 6. Review against the standard (expect COMPLIANT, 9 of 9)
SELECT COUNT(*) AS MATERIALS, COUNT_IF(RISK_CATEGORY IS NULL) AS UNRATED FROM WS_DM_RISK.GOLD.DP_MATERIAL_RISK_V1;   -- 26, 0
CALL WS_DM_GOVERNANCE.STANDARDS.CHECK_PRODUCT('WS_DM_RISK.GOLD.DP_MATERIAL_RISK_V1');

USE ROLE ACCOUNTADMIN;
USE SECONDARY ROLES ALL;
