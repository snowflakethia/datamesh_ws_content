-- =============================================================================
-- Setup 40 - Access boundaries, silver views and gold dynamic tables
-- =============================================================================
-- Access boundaries (who can read what):
--   WS_PROCUREMENT_PROVIDER  SAP vendors + purchase orders (bronze) -> own silver/gold
--   WS_RISK_PROVIDER         own GNN bronze -> own silver/gold
--   WS_FINANCE_CONSUMER      nothing yet: no bronze, no silver, no gold.
--                            Finance gets products only through listings (Lab 3).
--   WS_DATA_GOVERNOR         metadata only (granted in later labs)
--
-- Gold dynamic tables use REFRESH_MODE = FULL and TARGET_LAG = '1 day':
-- the data is small (each refresh takes under a second on XSMALL) and setup
-- never has to change the SAP snapshot tables, which it may not own.
-- A gold dynamic table is NOT yet a data product. Lab 1 adds what is missing.
-- Safe to re-run.
-- =============================================================================
USE ROLE ACCOUNTADMIN;
USE WAREHOUSE WS_DM_WH;

-- ---------- Procurement reads its SAP data products (bronze), read-only
GRANT USAGE ON DATABASE S4_ZVENDORINFO_DP_DELTA_SHARING_V1     TO ROLE WS_PROCUREMENT_PROVIDER;
GRANT USAGE ON DATABASE S4_ZPURCHASEORDERS_DP_DELTA_SHARING_V1 TO ROLE WS_PROCUREMENT_PROVIDER;
GRANT USAGE ON SCHEMA S4_ZVENDORINFO_DP_DELTA_SHARING_V1."s4_zvendorinfo_dp_srv:v1"         TO ROLE WS_PROCUREMENT_PROVIDER;
GRANT USAGE ON SCHEMA S4_ZPURCHASEORDERS_DP_DELTA_SHARING_V1."s4_zpurchaseorders_dp_srv:v1" TO ROLE WS_PROCUREMENT_PROVIDER;
GRANT SELECT ON TABLE S4_ZVENDORINFO_DP_DELTA_SHARING_V1."s4_zvendorinfo_dp_srv:v1"."s4custom_vendors"                 TO ROLE WS_PROCUREMENT_PROVIDER;
GRANT SELECT ON TABLE S4_ZPURCHASEORDERS_DP_DELTA_SHARING_V1."s4_zpurchaseorders_dp_srv:v1"."s4custom_purchase_orders" TO ROLE WS_PROCUREMENT_PROVIDER;

-- ---------- Procurement: silver (private) and gold
USE ROLE WS_PROCUREMENT_PROVIDER;
USE WAREHOUSE WS_DM_WH;

CREATE OR REPLACE VIEW WS_DM_PROCUREMENT.SILVER.VENDORS
  COMMENT = 'Conformed SAP vendor master. Private to Procurement (contains supplier phone numbers).'
AS SELECT
  VENDOR_ID,
  NAME                                      AS VENDOR_NAME,
  COUNTRY_CODE,
  CITY,
  PHONE,
  TIER::NUMBER(2,0)                         AS TIER,
  FINANCIAL_HEALTH_SCORE::NUMBER(5,2)       AS FINANCIAL_HEALTH_SCORE
FROM S4_ZVENDORINFO_DP_DELTA_SHARING_V1."s4_zvendorinfo_dp_srv:v1"."s4custom_vendors";

CREATE OR REPLACE VIEW WS_DM_PROCUREMENT.SILVER.PURCHASE_ORDERS
  COMMENT = 'Conformed SAP purchase orders with order value and open-order flag. Private to Procurement.'
AS SELECT
  PO_ID,
  VENDOR_ID,
  MATERIAL_ID,
  QUANTITY::NUMBER(12,0)                    AS QUANTITY,
  UNIT_PRICE::NUMBER(18,2)                  AS UNIT_PRICE,
  (QUANTITY * UNIT_PRICE)::NUMBER(18,2)     AS ORDER_VALUE,
  ORDER_DATE,
  DELIVERY_DATE,
  STATUS,
  (STATUS = 'OPEN')                         AS IS_OPEN
FROM S4_ZPURCHASEORDERS_DP_DELTA_SHARING_V1."s4_zpurchaseorders_dp_srv:v1"."s4custom_purchase_orders";

CREATE OR REPLACE DYNAMIC TABLE WS_DM_PROCUREMENT.GOLD.SUPPLIER_MASTER
  TARGET_LAG = '1 day' WAREHOUSE = WS_DM_WH REFRESH_MODE = FULL INITIALIZE = ON_CREATE
  COMMENT = 'One row per supplier. Gold candidate for the Supplier Master data product.'
AS SELECT VENDOR_ID, VENDOR_NAME, COUNTRY_CODE, CITY, TIER, FINANCIAL_HEALTH_SCORE
   FROM WS_DM_PROCUREMENT.SILVER.VENDORS;

CREATE OR REPLACE DYNAMIC TABLE WS_DM_PROCUREMENT.GOLD.OPEN_PURCHASE_ORDERS
  TARGET_LAG = '1 day' WAREHOUSE = WS_DM_WH REFRESH_MODE = FULL INITIALIZE = ON_CREATE
  COMMENT = 'One row per open purchase order. Gold candidate for the Open Purchase Orders data product.'
AS SELECT PO_ID, VENDOR_ID, MATERIAL_ID, QUANTITY, UNIT_PRICE, ORDER_VALUE, ORDER_DATE, DELIVERY_DATE, STATUS
   FROM WS_DM_PROCUREMENT.SILVER.PURCHASE_ORDERS
   WHERE IS_OPEN;

-- ---------- Risk: silver (private) and gold
USE ROLE WS_RISK_PROVIDER;
USE WAREHOUSE WS_DM_WH;

CREATE OR REPLACE VIEW WS_DM_RISK.SILVER.SUPPLIER_RISK_SCORES
  COMMENT = 'GNN supplier risk scores conformed to VENDOR_ID. Private to Risk (embeddings stay in bronze).'
AS SELECT
  NODE_ID                         AS VENDOR_ID,
  RISK_SCORE::NUMBER(6,4)         AS RISK_SCORE,
  RISK_CATEGORY,
  CONFIDENCE::NUMBER(4,2)         AS CONFIDENCE,
  MODEL_VERSION,
  CALCULATED_AT
FROM WS_DM_RISK.BRONZE.RISK_SCORES_PREDICTIONS
WHERE NODE_TYPE = 'SUPPLIER';

CREATE OR REPLACE DYNAMIC TABLE WS_DM_RISK.GOLD.SUPPLIER_RISK
  TARGET_LAG = '1 day' WAREHOUSE = WS_DM_WH REFRESH_MODE = FULL INITIALIZE = ON_CREATE
  COMMENT = 'One row per supplier with its GNN risk score and category. Gold candidate for the Supplier Risk data product.'
AS SELECT VENDOR_ID, RISK_SCORE, RISK_CATEGORY, CONFIDENCE, MODEL_VERSION, CALCULATED_AT
   FROM WS_DM_RISK.SILVER.SUPPLIER_RISK_SCORES;

-- ---------- Legacy central report (pre-mesh). Counts ALL orders, not open ones:
-- ---------- the Part 2 workshop starts from this disagreement.
USE ROLE ACCOUNTADMIN;
CREATE OR REPLACE VIEW WS_DM_ADMIN.LEGACY_REPORTS.VW_SUPPLIER_RISK
  COMMENT = 'Legacy central report from sap_ws_202611. Order value covers ALL order statuses.'
AS SELECT
  v.VENDOR_ID,
  v.NAME              AS VENDOR_NAME,
  v.COUNTRY_CODE,
  v.TIER,
  r.BASE_RISK_SCORE   AS REGION_RISK,
  rs.RISK_SCORE       AS GNN_RISK_SCORE,
  rs.RISK_CATEGORY,
  rs.CONFIDENCE,
  COALESCE(po.TOTAL_ORDERS, 0) AS TOTAL_ORDERS,
  COALESCE(po.TOTAL_VALUE, 0)  AS TOTAL_ORDER_VALUE
FROM S4_ZVENDORINFO_DP_DELTA_SHARING_V1."s4_zvendorinfo_dp_srv:v1"."s4custom_vendors" v
LEFT JOIN WS_DM_EXTERNAL.RAW.REGIONS_EXTERNAL r ON v.COUNTRY_CODE = r.REGION_CODE
LEFT JOIN WS_DM_RISK.BRONZE.RISK_SCORES_PREDICTIONS rs ON v.VENDOR_ID = rs.NODE_ID AND rs.NODE_TYPE = 'SUPPLIER'
LEFT JOIN (
  SELECT VENDOR_ID, COUNT(*) AS TOTAL_ORDERS, SUM(QUANTITY * UNIT_PRICE) AS TOTAL_VALUE
  FROM S4_ZPURCHASEORDERS_DP_DELTA_SHARING_V1."s4_zpurchaseorders_dp_srv:v1"."s4custom_purchase_orders"
  GROUP BY VENDOR_ID
) po ON v.VENDOR_ID = po.VENDOR_ID;
