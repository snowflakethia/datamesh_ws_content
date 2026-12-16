-- =============================================================================
-- 90 - CFO dashboard (Streamlit in Snowflake): the hook of the 90-minute session
-- =============================================================================
-- Run as ACCOUNTADMIN after snowsight/01_setup.sql (docs/PREWORK_GUIDE.md, Part B step 8).
-- Creates:
--   WS_DM_ADMIN.LEGACY_REPORTS.VW_CFO_EXPOSURE_SUMMARY  one-row summary of the legacy report
--   WS_DM_FINANCE.APPS.CFO_EXPOSURE_DASHBOARD           Streamlit app owned by WS_FINANCE_CONSUMER
-- Finance gets SELECT on the one-row summary only: no SAP rows, so readiness row R10 still passes.
-- The app reads WS_DM_FINANCE.GOLD.DP_FINANCIAL_EXPOSURE_V1 when Lab 3 has built it.
-- CHECKPOINT (result of the LAST statement): one row, EXPOSURE_PCT 12.98, ORDERS_COUNTED 120.
-- Teardown: removed with the WS_DM_FINANCE and WS_DM_ADMIN databases. Safe to re-run.
-- =============================================================================
USE ROLE ACCOUNTADMIN;
USE SECONDARY ROLES NONE;
USE WAREHOUSE WS_DM_WH;
ALTER GIT REPOSITORY WS_DM_ADMIN.GIT.DATAMESH_WS_CONTENT FETCH;

-- The legacy central number, aggregated so Finance sees the answer and not the rows
CREATE OR REPLACE SECURE VIEW WS_DM_ADMIN.LEGACY_REPORTS.VW_CFO_EXPOSURE_SUMMARY
  COMMENT = 'One-row summary of VW_SUPPLIER_RISK for the CFO dashboard. Counts ALL orders (open and closed).'
AS SELECT
  SUM(TOTAL_ORDERS)                                                     AS ORDERS_COUNTED,
  SUM(TOTAL_ORDER_VALUE)                                                AS TOTAL_ORDER_VALUE,
  SUM(IFF(RISK_CATEGORY IN ('HIGH', 'CRITICAL'), TOTAL_ORDER_VALUE, 0)) AS HIGH_CRITICAL_VALUE,
  ROUND(100 * SUM(IFF(RISK_CATEGORY IN ('HIGH', 'CRITICAL'), TOTAL_ORDER_VALUE, 0))
            / SUM(TOTAL_ORDER_VALUE), 2)::NUMBER(6,2)                   AS EXPOSURE_PCT
FROM WS_DM_ADMIN.LEGACY_REPORTS.VW_SUPPLIER_RISK;

GRANT USAGE  ON DATABASE WS_DM_ADMIN                                     TO ROLE WS_FINANCE_CONSUMER;
GRANT USAGE  ON SCHEMA   WS_DM_ADMIN.LEGACY_REPORTS                      TO ROLE WS_FINANCE_CONSUMER;
GRANT SELECT ON VIEW     WS_DM_ADMIN.LEGACY_REPORTS.VW_CFO_EXPOSURE_SUMMARY TO ROLE WS_FINANCE_CONSUMER;

-- The app lives in the Finance domain and runs with Finance's privileges
USE ROLE WS_FINANCE_CONSUMER;
CREATE SCHEMA IF NOT EXISTS WS_DM_FINANCE.APPS COMMENT = 'Finance domain applications';
CREATE STAGE IF NOT EXISTS WS_DM_FINANCE.APPS.APP_STAGE COMMENT = 'Source files of Finance applications';

-- ACCOUNTADMIN reads the Git repository and copies the app into Finance's stage
-- (a Streamlit app cannot change owner, so Finance must create it)
USE ROLE ACCOUNTADMIN;
COPY FILES INTO @WS_DM_FINANCE.APPS.APP_STAGE/cfo_dashboard/
  FROM @WS_DM_ADMIN.GIT.DATAMESH_WS_CONTENT/branches/main/streamlit/cfo_dashboard/;

USE ROLE WS_FINANCE_CONSUMER;
CREATE OR REPLACE STREAMLIT WS_DM_FINANCE.APPS.CFO_EXPOSURE_DASHBOARD
  FROM '@WS_DM_FINANCE.APPS.APP_STAGE/cfo_dashboard'
  MAIN_FILE = 'streamlit_app.py'
  QUERY_WAREHOUSE = WS_DM_WH
  TITLE = 'Supplier Risk Exposure - CFO view'
  COMMENT = 'Data mesh workshop - CFO dashboard: legacy report vs Finance data product';
ALTER STREAMLIT WS_DM_FINANCE.APPS.CFO_EXPOSURE_DASHBOARD ADD LIVE VERSION FROM LAST;

-- CHECKPOINT: what the dashboard's left tile shows, read with Finance's own privileges
SELECT ORDERS_COUNTED, TOTAL_ORDER_VALUE, HIGH_CRITICAL_VALUE, EXPOSURE_PCT
FROM WS_DM_ADMIN.LEGACY_REPORTS.VW_CFO_EXPOSURE_SUMMARY;
USE ROLE ACCOUNTADMIN;
USE SECONDARY ROLES ALL;
