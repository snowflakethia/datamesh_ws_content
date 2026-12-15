-- =============================================================================
-- Lab 1 solution - Data as a Product
-- =============================================================================
-- Part A: Procurement turns OPEN_PURCHASE_ORDERS into DP_OPEN_PURCHASE_ORDERS_V1
--         (the steps participants do by hand in the lab).
-- Part B: the same pattern for DP_SUPPLIER_MASTER_V1 (Procurement) and
--         DP_SUPPLIER_RISK_V1 (Risk). Participants run Part B as one block.
-- The contract for each product is in contracts/. Every value below comes from it.
-- Safe to re-run.
-- =============================================================================
USE SECONDARY ROLES NONE;   -- platform rule 1: see exactly what the domain role can do
USE WAREHOUSE WS_DM_WH;

-- =============================================================================
-- PART A - Open Purchase Orders (owner: Procurement)
-- =============================================================================
USE ROLE WS_PROCUREMENT_PROVIDER;

-- A1. Quality first: attach the checks early, results arrive in about 5 minutes.
ALTER DYNAMIC TABLE WS_DM_PROCUREMENT.GOLD.OPEN_PURCHASE_ORDERS SET DATA_METRIC_SCHEDULE = '5 MINUTE';
ALTER DYNAMIC TABLE WS_DM_PROCUREMENT.GOLD.OPEN_PURCHASE_ORDERS
  ADD DATA METRIC FUNCTION SNOWFLAKE.CORE.NULL_COUNT ON (VENDOR_ID) EXPECTATION every_order_has_a_supplier (VALUE = 0);
ALTER DYNAMIC TABLE WS_DM_PROCUREMENT.GOLD.OPEN_PURCHASE_ORDERS
  ADD DATA METRIC FUNCTION SNOWFLAKE.CORE.DUPLICATE_COUNT ON (PO_ID) EXPECTATION po_id_is_unique (VALUE = 0);
ALTER DYNAMIC TABLE WS_DM_PROCUREMENT.GOLD.OPEN_PURCHASE_ORDERS
  ADD DATA METRIC FUNCTION WS_DM_GOVERNANCE.QUALITY.LEAD_TIME_OVER_60_DAYS ON (ORDER_DATE, DELIVERY_DATE)
  EXPECTATION lead_time_within_policy (VALUE = 0);

-- A2. The interface: a secure view with a business description and a data dictionary.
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

-- A3. Ownership and lifecycle, recorded with the enterprise standard tags.
ALTER VIEW WS_DM_PROCUREMENT.GOLD.DP_OPEN_PURCHASE_ORDERS_V1 SET TAG
  WS_DM_GOVERNANCE.STANDARDS.DATA_DOMAIN    = 'PROCUREMENT',
  WS_DM_GOVERNANCE.STANDARDS.DATA_OWNER     = 'WS_PROCUREMENT_PROVIDER',
  WS_DM_GOVERNANCE.STANDARDS.PRODUCT_STATUS = 'CANDIDATE';

-- A4. Who to ask: a steward contact in Horizon Catalog.
CREATE CONTACT IF NOT EXISTS WS_DM_GOVERNANCE.STANDARDS.PROCUREMENT_DATA_STEWARD
  EMAIL_DISTRIBUTION_LIST = 'procurement-data-steward@example.com'
  COMMENT = 'Procurement data steward - support for Procurement data products';
ALTER VIEW WS_DM_PROCUREMENT.GOLD.DP_OPEN_PURCHASE_ORDERS_V1
  SET CONTACT STEWARD = WS_DM_GOVERNANCE.STANDARDS.PROCUREMENT_DATA_STEWARD;

-- A5. Check the product against the enterprise standard (Lab 1 checkpoint).
CALL WS_DM_GOVERNANCE.STANDARDS.CHECK_PRODUCT('WS_DM_PROCUREMENT.GOLD.DP_OPEN_PURCHASE_ORDERS_V1');

-- =============================================================================
-- PART B - the other two products (same pattern)
-- =============================================================================
-- B1. Supplier Master (owner: Procurement). Phone numbers stay in silver.
ALTER DYNAMIC TABLE WS_DM_PROCUREMENT.GOLD.SUPPLIER_MASTER SET DATA_METRIC_SCHEDULE = '5 MINUTE';
ALTER DYNAMIC TABLE WS_DM_PROCUREMENT.GOLD.SUPPLIER_MASTER
  ADD DATA METRIC FUNCTION SNOWFLAKE.CORE.DUPLICATE_COUNT ON (VENDOR_ID) EXPECTATION vendor_id_is_unique (VALUE = 0);
ALTER DYNAMIC TABLE WS_DM_PROCUREMENT.GOLD.SUPPLIER_MASTER
  ADD DATA METRIC FUNCTION SNOWFLAKE.CORE.NULL_COUNT ON (COUNTRY_CODE) EXPECTATION every_supplier_has_a_country (VALUE = 0);

CREATE OR REPLACE SECURE VIEW WS_DM_PROCUREMENT.GOLD.DP_SUPPLIER_MASTER_V1 (
  VENDOR_ID              COMMENT 'Supplier number (SAP LIFNR). Primary key.',
  VENDOR_NAME            COMMENT 'Supplier legal name.',
  COUNTRY_CODE           COMMENT 'ISO 3166 alpha-3 country of the supplier.',
  CITY                   COMMENT 'Supplier city.',
  TIER                   COMMENT 'Supply chain tier (1 = direct supplier).',
  FINANCIAL_HEALTH_SCORE COMMENT 'Financial health score, 0 (weak) to 1 (strong).'
)
COMMENT = 'Data product: Supplier Master v1. One row per supplier. Owner: Procurement (WS_PROCUREMENT_PROVIDER). Refreshed daily. Phone numbers are withheld. Contract: contracts/dp_supplier_master_v1.yaml'
AS SELECT VENDOR_ID, VENDOR_NAME, COUNTRY_CODE, CITY, TIER, FINANCIAL_HEALTH_SCORE
   FROM WS_DM_PROCUREMENT.GOLD.SUPPLIER_MASTER;

ALTER VIEW WS_DM_PROCUREMENT.GOLD.DP_SUPPLIER_MASTER_V1 SET TAG
  WS_DM_GOVERNANCE.STANDARDS.DATA_DOMAIN    = 'PROCUREMENT',
  WS_DM_GOVERNANCE.STANDARDS.DATA_OWNER     = 'WS_PROCUREMENT_PROVIDER',
  WS_DM_GOVERNANCE.STANDARDS.PRODUCT_STATUS = 'CANDIDATE';
ALTER VIEW WS_DM_PROCUREMENT.GOLD.DP_SUPPLIER_MASTER_V1
  SET CONTACT STEWARD = WS_DM_GOVERNANCE.STANDARDS.PROCUREMENT_DATA_STEWARD;

-- B2. Supplier Risk (owner: Risk Intelligence)
USE ROLE WS_RISK_PROVIDER;
ALTER DYNAMIC TABLE WS_DM_RISK.GOLD.SUPPLIER_RISK SET DATA_METRIC_SCHEDULE = '5 MINUTE';
ALTER DYNAMIC TABLE WS_DM_RISK.GOLD.SUPPLIER_RISK
  ADD DATA METRIC FUNCTION SNOWFLAKE.CORE.DUPLICATE_COUNT ON (VENDOR_ID) EXPECTATION one_score_per_supplier (VALUE = 0);
ALTER DYNAMIC TABLE WS_DM_RISK.GOLD.SUPPLIER_RISK
  ADD DATA METRIC FUNCTION SNOWFLAKE.CORE.NULL_COUNT ON (RISK_CATEGORY) EXPECTATION every_supplier_is_rated (VALUE = 0);

CREATE OR REPLACE SECURE VIEW WS_DM_RISK.GOLD.DP_SUPPLIER_RISK_V1 (
  VENDOR_ID     COMMENT 'Supplier number (SAP LIFNR). Primary key. Join key to Procurement products.',
  RISK_SCORE    COMMENT 'GNN supplier risk score, 0 (low) to 1 (high).',
  RISK_CATEGORY COMMENT 'LOW, MEDIUM, HIGH or CRITICAL, derived from RISK_SCORE.',
  CONFIDENCE    COMMENT 'Model confidence in the score, 0 to 1.',
  MODEL_VERSION COMMENT 'Version of the GNN model that produced the score.',
  CALCULATED_AT COMMENT 'When the score was calculated.'
)
COMMENT = 'Data product: Supplier Risk v1. One row per supplier with its GNN risk score. Owner: Risk Intelligence (WS_RISK_PROVIDER). Refreshed daily. Contract: contracts/dp_supplier_risk_v1.yaml'
AS SELECT VENDOR_ID, RISK_SCORE, RISK_CATEGORY, CONFIDENCE, MODEL_VERSION, CALCULATED_AT
   FROM WS_DM_RISK.GOLD.SUPPLIER_RISK;

ALTER VIEW WS_DM_RISK.GOLD.DP_SUPPLIER_RISK_V1 SET TAG
  WS_DM_GOVERNANCE.STANDARDS.DATA_DOMAIN    = 'RISK',
  WS_DM_GOVERNANCE.STANDARDS.DATA_OWNER     = 'WS_RISK_PROVIDER',
  WS_DM_GOVERNANCE.STANDARDS.PRODUCT_STATUS = 'CANDIDATE';
CREATE CONTACT IF NOT EXISTS WS_DM_GOVERNANCE.STANDARDS.RISK_DATA_STEWARD
  EMAIL_DISTRIBUTION_LIST = 'risk-data-steward@example.com'
  COMMENT = 'Risk Intelligence data steward - support for Risk data products';
ALTER VIEW WS_DM_RISK.GOLD.DP_SUPPLIER_RISK_V1
  SET CONTACT STEWARD = WS_DM_GOVERNANCE.STANDARDS.RISK_DATA_STEWARD;

-- =============================================================================
-- CHECKPOINT - all three products against the standard
-- =============================================================================
USE ROLE WS_PROCUREMENT_PROVIDER;
CALL WS_DM_GOVERNANCE.STANDARDS.CHECK_PRODUCT('WS_DM_PROCUREMENT.GOLD.DP_SUPPLIER_MASTER_V1');
USE ROLE WS_RISK_PROVIDER;
CALL WS_DM_GOVERNANCE.STANDARDS.CHECK_PRODUCT('WS_DM_RISK.GOLD.DP_SUPPLIER_RISK_V1');

USE ROLE ACCOUNTADMIN;
USE SECONDARY ROLES ALL;
