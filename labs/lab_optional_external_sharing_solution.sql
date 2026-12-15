-- =============================================================================
-- Optional lab solution - External Sharing (main account -> partner account)
-- =============================================================================
-- Procurement offers Open Purchase Orders to an external logistics partner in
-- another Snowflake organisation, as a free PRIVATE listing. Not public: only
-- the named account can see it. Platform rule 2: a separate _EXT_SHARE.
-- Before you run: replace <PARTNER_ORG>.<PARTNER_ACCOUNT> with the identifier
-- that 02_setup_partner.sql printed in row P04 (for example LCOAEVD.YL64429).
-- Both accounts must be in the same region (02_setup_partner.sql row P03).
-- =============================================================================

-- ===== PART A: MAIN account (provider) =======================================
USE SECONDARY ROLES NONE;
USE ROLE WS_PROCUREMENT_PROVIDER;
USE WAREHOUSE WS_DM_WH;

-- SAP usage rights: this product is SAP-sourced. Check the SAP agreement and
-- BDC Connect usage rights before sharing outside the organisation in production.
CREATE SHARE IF NOT EXISTS DP_OPEN_PURCHASE_ORDERS_V1_EXT_SHARE
  COMMENT = 'Share behind the private listing of DP_OPEN_PURCHASE_ORDERS_V1 for the logistics partner';
GRANT USAGE ON DATABASE WS_DM_PROCUREMENT TO SHARE DP_OPEN_PURCHASE_ORDERS_V1_EXT_SHARE;
GRANT USAGE ON SCHEMA WS_DM_PROCUREMENT.GOLD TO SHARE DP_OPEN_PURCHASE_ORDERS_V1_EXT_SHARE;
GRANT SELECT ON VIEW WS_DM_PROCUREMENT.GOLD.DP_OPEN_PURCHASE_ORDERS_V1 TO SHARE DP_OPEN_PURCHASE_ORDERS_V1_EXT_SHARE;

CALL WS_DM_GOVERNANCE.STANDARDS.PUBLISH_PRIVATE_LISTING(
  'DP_OPEN_PURCHASE_ORDERS_V1_PARTNER',
  'DP_OPEN_PURCHASE_ORDERS_V1_EXT_SHARE',
  '<PARTNER_ORG>.<PARTNER_ACCOUNT>',
  'Open Purchase Orders v1 (logistics partner)',
  'Open purchase orders with promised delivery dates, for delivery planning. One row per open order. Owner: Procurement. Synthetic data.');

SHOW LISTINGS LIKE 'DP_OPEN_PURCHASE_ORDERS_V1_PARTNER';
SELECT "name", "state", "global_name", "distribution" FROM TABLE(RESULT_SCAN(LAST_QUERY_ID()));   -- PUBLISHED, EXTERNAL

-- ===== PART B: PARTNER account (consumer) - run there as ACCOUNTADMIN ========
-- Snowsight: Data sharing > External sharing > Shared with you shows the listing.
-- Select it, then Get, and name the database WS_DM_FROM_SUPPLIER. Or in SQL:
--
-- USE ROLE ACCOUNTADMIN;
-- SHOW AVAILABLE LISTINGS;   -- find "Open Purchase Orders v1 (logistics partner)" and copy its global_name
-- CREATE DATABASE WS_DM_FROM_SUPPLIER FROM LISTING '<global_name>';
-- GRANT IMPORTED PRIVILEGES ON DATABASE WS_DM_FROM_SUPPLIER TO ROLE WS_DM_PARTNER_ROLE;
-- USE ROLE WS_DM_PARTNER_ROLE;
-- USE WAREHOUSE WS_DM_PARTNER_WH;
-- SELECT DELIVERY_DATE, COUNT(*) AS ORDERS, SUM(QUANTITY) AS UNITS
-- FROM WS_DM_FROM_SUPPLIER.GOLD.DP_OPEN_PURCHASE_ORDERS_V1
-- GROUP BY 1 ORDER BY 1;                                   -- 35 open orders in total
-- SHOW SCHEMAS IN DATABASE WS_DM_FROM_SUPPLIER;          -- only GOLD and INFORMATION_SCHEMA: no bronze, no silver

-- ===== PART C: MAIN account - stop sharing ===================================
-- USE ROLE WS_PROCUREMENT_PROVIDER;
-- ALTER LISTING DP_OPEN_PURCHASE_ORDERS_V1_PARTNER UNPUBLISH;   -- stops NEW consumers only; the partner still has access
-- DROP LISTING DP_OPEN_PURCHASE_ORDERS_V1_PARTNER;              -- existing consumers lose access
--   (same effect: REVOKE SELECT ... FROM SHARE, or remove the account from the listing targets)
