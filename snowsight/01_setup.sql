-- =============================================================================
-- STEP 1 - Setup of the MAIN account (single run)
-- =============================================================================
-- Run from the Git workspace datamesh_ws_content (see docs/PREWORK_GUIDE.md).
-- Role: ACCOUNTADMIN. Select Run All. Takes about 2 minutes.
--
-- What it builds:
--   Bronze  SAP BDC snapshot (4 databases, 219 rows) + external and GNN data (648 rows)
--   Roles   WS_PROCUREMENT_PROVIDER, WS_RISK_PROVIDER, WS_FINANCE_CONSUMER,
--           WS_DATA_GOVERNOR, WS_DM_ADMIN_ROLE, and warehouse WS_DM_WH (XSMALL)
--   Domains WS_DM_PROCUREMENT, WS_DM_RISK, WS_DM_FINANCE, WS_DM_GOVERNANCE
--   Silver  conformed views, private to each domain
--   Gold    3 dynamic tables: SUPPLIER_MASTER, OPEN_PURCHASE_ORDERS, SUPPLIER_RISK
--   Platform the quality library, the product standard check and the publishing helper
--
-- CHECKPOINT 1 (result of the LAST statement): a readiness table in which every
-- row is PASS, ending with  R00 OVERALL  11/11 PASS.
-- Safe to re-run.
-- =============================================================================
USE ROLE ACCOUNTADMIN;
ALTER GIT REPOSITORY WS_DM_ADMIN.GIT.DATAMESH_WS_CONTENT FETCH;

EXECUTE IMMEDIATE FROM @WS_DM_ADMIN.GIT.DATAMESH_WS_CONTENT/branches/main/sql/setup/10_roles_warehouse.sql;
EXECUTE IMMEDIATE FROM @WS_DM_ADMIN.GIT.DATAMESH_WS_CONTENT/branches/main/sql/setup/20_databases.sql;

-- A Git repository cannot be read by COPY INTO, so the CSV files are copied to a stage first.
COPY FILES INTO @WS_DM_ADMIN.FILES.DATA_STAGE/sap/
  FROM @WS_DM_ADMIN.GIT.DATAMESH_WS_CONTENT/branches/main/data/sap/;
COPY FILES INTO @WS_DM_ADMIN.FILES.DATA_STAGE/external/
  FROM @WS_DM_ADMIN.GIT.DATAMESH_WS_CONTENT/branches/main/data/external/;

EXECUTE IMMEDIATE FROM @WS_DM_ADMIN.GIT.DATAMESH_WS_CONTENT/branches/main/sql/setup/30_bronze_load.sql;
EXECUTE IMMEDIATE FROM @WS_DM_ADMIN.GIT.DATAMESH_WS_CONTENT/branches/main/sql/setup/40_domains_silver_gold.sql;
EXECUTE IMMEDIATE FROM @WS_DM_ADMIN.GIT.DATAMESH_WS_CONTENT/branches/main/sql/setup/50_governance_standards.sql;
EXECUTE IMMEDIATE FROM @WS_DM_ADMIN.GIT.DATAMESH_WS_CONTENT/branches/main/sql/setup/60_boundary_probe.sql;
EXECUTE IMMEDIATE FROM @WS_DM_ADMIN.GIT.DATAMESH_WS_CONTENT/branches/main/sql/setup/70_quality_library.sql;
EXECUTE IMMEDIATE FROM @WS_DM_ADMIN.GIT.DATAMESH_WS_CONTENT/branches/main/sql/setup/80_product_standard.sql;

-- CHECKPOINT 1
EXECUTE IMMEDIATE FROM @WS_DM_ADMIN.GIT.DATAMESH_WS_CONTENT/branches/main/sql/validation/readiness_check.sql;
