-- =============================================================================
-- Lab 2 solution - Internal Sharing (provider view)
-- =============================================================================
-- Procurement and Risk publish their products as organisational listings.
-- Each listing definition in sql/listings/ is generated from the product's
-- contract, so the listing text is never retyped.
--   Discovery: all internal accounts   Access: the roles named in the contract
--   Finance:   discovers all three, but must REQUEST access (Lab 3)
-- Prerequisite: Lab 1 (the three DP_*_V1 secure views exist).
-- In the Git workspace, run each file below (or Run All here).
-- =============================================================================
USE ROLE ACCOUNTADMIN;
ALTER GIT REPOSITORY WS_DM_ADMIN.GIT.DATAMESH_WS_CONTENT FETCH;

-- Procurement publishes two products
EXECUTE IMMEDIATE FROM @WS_DM_ADMIN.GIT.DATAMESH_WS_CONTENT/branches/main/sql/listings/dp_supplier_master_v1.sql;
EXECUTE IMMEDIATE FROM @WS_DM_ADMIN.GIT.DATAMESH_WS_CONTENT/branches/main/sql/listings/dp_open_purchase_orders_v1.sql;
-- Risk publishes one
EXECUTE IMMEDIATE FROM @WS_DM_ADMIN.GIT.DATAMESH_WS_CONTENT/branches/main/sql/listings/dp_supplier_risk_v1.sql;

-- CHECKPOINT 2: three published organisational listings, each with its own share
USE ROLE ACCOUNTADMIN;
SHOW LISTINGS LIKE 'DP_%';
SELECT "name" AS LISTING, "state" AS STATE, "owner" AS OWNER, "uniform_listing_locator" AS ULL
FROM TABLE(RESULT_SCAN(LAST_QUERY_ID())) ORDER BY 1;
