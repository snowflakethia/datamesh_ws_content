-- =============================================================================
-- Lab 3 solution - Internal Marketplace (consumer view, then Finance as producer)
-- =============================================================================
-- Prerequisite: Lab 2 (three published listings).
-- Part A  Finance is denied, requests access, owners approve
-- Part B  Finance consumes the three products through their listings
-- Part C  Finance builds DP_FINANCIAL_EXPOSURE_V1 and checks the 13.33% number
-- Part D  Finance publishes its own product: the consumer becomes a producer
-- In Snowsight, requests are made in Catalog > Internal Marketplace (Request access)
-- and approved in Data sharing > Internal sharing > Requests. Part A shows the
-- SQL equivalent of the approval.
-- =============================================================================
USE SECONDARY ROLES NONE;   -- platform rule 1
USE WAREHOUSE WS_DM_WH;

-- =============================================================================
-- PART A - request and approval
-- =============================================================================
-- A1. Finance can discover the products but not query them yet (expect: not authorized)
USE ROLE WS_FINANCE_CONSUMER;
-- SELECT COUNT(*) FROM ORGDATACLOUD$INTERNAL$DP_OPEN_PURCHASE_ORDERS_V1.GOLD.DP_OPEN_PURCHASE_ORDERS_V1;

-- A2. Each owner approves Finance (same effect as Approve in Internal sharing > Requests)
USE ROLE WS_PROCUREMENT_PROVIDER;
CALL WS_DM_GOVERNANCE.STANDARDS.SET_ORG_LISTING_ACCESS('DP_SUPPLIER_MASTER_V1', 'WS_FINANCE_CONSUMER', TRUE);
CALL WS_DM_GOVERNANCE.STANDARDS.SET_ORG_LISTING_ACCESS('DP_OPEN_PURCHASE_ORDERS_V1', 'WS_FINANCE_CONSUMER', TRUE);
USE ROLE WS_RISK_PROVIDER;
CALL WS_DM_GOVERNANCE.STANDARDS.SET_ORG_LISTING_ACCESS('DP_SUPPLIER_RISK_V1', 'WS_FINANCE_CONSUMER', TRUE);

-- Access takes about a minute to arrive.
CALL SYSTEM$WAIT(60);

-- =============================================================================
-- PART B - consume through the Uniform Listing Locator (no copy, no SAP access)
-- =============================================================================
USE ROLE WS_FINANCE_CONSUMER;
SELECT COUNT(*) AS SUPPLIERS   FROM ORGDATACLOUD$INTERNAL$DP_SUPPLIER_MASTER_V1.GOLD.DP_SUPPLIER_MASTER_V1;            -- 50
SELECT COUNT(*) AS OPEN_ORDERS FROM ORGDATACLOUD$INTERNAL$DP_OPEN_PURCHASE_ORDERS_V1.GOLD.DP_OPEN_PURCHASE_ORDERS_V1;  -- 35
SELECT COUNT(*) AS RATED       FROM ORGDATACLOUD$INTERNAL$DP_SUPPLIER_RISK_V1.GOLD.DP_SUPPLIER_RISK_V1;                -- 50

-- =============================================================================
-- PART C - Finance builds its own product from three products
-- =============================================================================
CREATE OR REPLACE SECURE VIEW WS_DM_FINANCE.GOLD.DP_FINANCIAL_EXPOSURE_V1 (
  VENDOR_ID               COMMENT 'Supplier number (SAP LIFNR), from DP_OPEN_PURCHASE_ORDERS_V1. Primary key.',
  VENDOR_NAME             COMMENT 'Supplier name, from DP_SUPPLIER_MASTER_V1.',
  COUNTRY_CODE            COMMENT 'Supplier country, from DP_SUPPLIER_MASTER_V1.',
  RISK_CATEGORY           COMMENT 'Supplier risk category, from DP_SUPPLIER_RISK_V1.',
  IS_HIGH_RISK            COMMENT 'TRUE when RISK_CATEGORY is HIGH or CRITICAL.',
  OPEN_ORDERS             COMMENT 'Number of open purchase orders with the supplier.',
  OPEN_ORDER_VALUE        COMMENT 'Sum of ORDER_VALUE of the supplier''s open orders.',
  SHARE_OF_OPEN_VALUE_PCT COMMENT 'OPEN_ORDER_VALUE as a percentage of all open order value.'
)
COMMENT = 'Data product: Financial Exposure v1. One row per supplier with open purchase orders, with its risk category and share of open order value. Owner: Finance (WS_FINANCE_CONSUMER). Refreshed live from three source products (daily in production). Contract: contracts/dp_financial_exposure_v1.yaml'
AS
WITH orders AS (
  SELECT VENDOR_ID, COUNT(*) AS OPEN_ORDERS, SUM(ORDER_VALUE) AS OPEN_ORDER_VALUE
  FROM ORGDATACLOUD$INTERNAL$DP_OPEN_PURCHASE_ORDERS_V1.GOLD.DP_OPEN_PURCHASE_ORDERS_V1
  GROUP BY VENDOR_ID
)
SELECT o.VENDOR_ID,
       s.VENDOR_NAME,
       s.COUNTRY_CODE,
       r.RISK_CATEGORY,
       r.RISK_CATEGORY IN ('HIGH', 'CRITICAL')                                     AS IS_HIGH_RISK,
       o.OPEN_ORDERS,
       o.OPEN_ORDER_VALUE,
       ROUND(100 * o.OPEN_ORDER_VALUE / SUM(o.OPEN_ORDER_VALUE) OVER (), 2)::NUMBER(6,2) AS SHARE_OF_OPEN_VALUE_PCT
FROM orders o
LEFT JOIN ORGDATACLOUD$INTERNAL$DP_SUPPLIER_MASTER_V1.GOLD.DP_SUPPLIER_MASTER_V1 s ON o.VENDOR_ID = s.VENDOR_ID
LEFT JOIN ORGDATACLOUD$INTERNAL$DP_SUPPLIER_RISK_V1.GOLD.DP_SUPPLIER_RISK_V1     r ON o.VENDOR_ID = r.VENDOR_ID;

-- CHECKPOINT 3: the business answer, using only published products
SELECT ROUND(100 * SUM(IFF(IS_HIGH_RISK, OPEN_ORDER_VALUE, 0)) / SUM(OPEN_ORDER_VALUE), 2) AS EXPOSURE_PCT,   -- 13.33
       SUM(IFF(IS_HIGH_RISK, OPEN_ORDER_VALUE, 0))                                          AS EXPOSED_VALUE,  -- 4939484.84
       COUNT_IF(IS_HIGH_RISK)                                                               AS EXPOSED_SUPPLIERS, -- 4
       COUNT(*)                                                                             AS SUPPLIERS          -- 25
FROM WS_DM_FINANCE.GOLD.DP_FINANCIAL_EXPOSURE_V1;

SELECT RISK_CATEGORY, SUM(OPEN_ORDERS) AS OPEN_ORDERS, COUNT(*) AS SUPPLIERS,
       SUM(OPEN_ORDER_VALUE) AS OPEN_ORDER_VALUE, SUM(SHARE_OF_OPEN_VALUE_PCT) AS EXPOSURE_PCT
FROM WS_DM_FINANCE.GOLD.DP_FINANCIAL_EXPOSURE_V1
GROUP BY RISK_CATEGORY ORDER BY OPEN_ORDER_VALUE;

-- Finance still cannot read Procurement's SAP data or silver (expect: not authorized)
-- SELECT COUNT(*) FROM WS_DM_PROCUREMENT.SILVER.PURCHASE_ORDERS;

-- =============================================================================
-- PART D - the consumer becomes a producer
-- =============================================================================
-- D1. Contract fields in Horizon Catalog: quality, tags, steward
ALTER VIEW WS_DM_FINANCE.GOLD.DP_FINANCIAL_EXPOSURE_V1 SET DATA_METRIC_SCHEDULE = '5 MINUTE';
ALTER VIEW WS_DM_FINANCE.GOLD.DP_FINANCIAL_EXPOSURE_V1
  ADD DATA METRIC FUNCTION SNOWFLAKE.CORE.DUPLICATE_COUNT ON (VENDOR_ID) EXPECTATION one_row_per_supplier (VALUE = 0);
ALTER VIEW WS_DM_FINANCE.GOLD.DP_FINANCIAL_EXPOSURE_V1
  ADD DATA METRIC FUNCTION SNOWFLAKE.CORE.NULL_COUNT ON (RISK_CATEGORY) EXPECTATION every_supplier_is_rated (VALUE = 0);
ALTER VIEW WS_DM_FINANCE.GOLD.DP_FINANCIAL_EXPOSURE_V1 SET TAG
  WS_DM_GOVERNANCE.STANDARDS.DATA_DOMAIN    = 'FINANCE',
  WS_DM_GOVERNANCE.STANDARDS.DATA_OWNER     = 'WS_FINANCE_CONSUMER',
  WS_DM_GOVERNANCE.STANDARDS.PRODUCT_STATUS = 'CANDIDATE';
CREATE CONTACT IF NOT EXISTS WS_DM_GOVERNANCE.STANDARDS.FINANCE_DATA_STEWARD
  EMAIL_DISTRIBUTION_LIST = 'finance-data-steward@example.com'
  COMMENT = 'Finance data steward - support for Finance data products';
ALTER VIEW WS_DM_FINANCE.GOLD.DP_FINANCIAL_EXPOSURE_V1
  SET CONTACT STEWARD = WS_DM_GOVERNANCE.STANDARDS.FINANCE_DATA_STEWARD;

CALL WS_DM_GOVERNANCE.STANDARDS.CHECK_PRODUCT('WS_DM_FINANCE.GOLD.DP_FINANCIAL_EXPOSURE_V1');

-- D2. Publish it (listing generated from contracts/dp_financial_exposure_v1.yaml)
USE ROLE ACCOUNTADMIN;
EXECUTE IMMEDIATE FROM @WS_DM_ADMIN.GIT.DATAMESH_WS_CONTENT/branches/main/sql/listings/dp_financial_exposure_v1.sql;

-- D3. Another team uses Finance's product (the governor, granted access in the contract)
USE SECONDARY ROLES NONE;
USE ROLE WS_DATA_GOVERNOR;
USE WAREHOUSE WS_DM_WH;
CALL SYSTEM$WAIT(60);
SELECT ROUND(100 * SUM(IFF(IS_HIGH_RISK, OPEN_ORDER_VALUE, 0)) / SUM(OPEN_ORDER_VALUE), 2) AS EXPOSURE_PCT
FROM ORGDATACLOUD$INTERNAL$DP_FINANCIAL_EXPOSURE_V1.GOLD.DP_FINANCIAL_EXPOSURE_V1;   -- 13.33

USE ROLE ACCOUNTADMIN;
USE SECONDARY ROLES ALL;
