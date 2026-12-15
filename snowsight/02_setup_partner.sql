-- =============================================================================
-- STEP 2 - Setup of the PARTNER account (single run)
-- =============================================================================
-- The partner account plays an external logistics partner in a SEPARATE
-- Snowflake organisation. It only consumes a private listing (optional
-- External Sharing lab), so it needs a role and a small warehouse, nothing else.
--
-- HOW TO RUN: sign in to the PARTNER account. Open
--   https://raw.githubusercontent.com/snowflakethia/datamesh_ws_content/main/snowsight/02_setup_partner.sql
-- copy everything, paste into Workspaces > My Workspace > + Add new > SQL File,
-- set the role to ACCOUNTADMIN and select Run All.
--
-- CHECKPOINT 2 (result of the LAST statement): 4 rows, all PASS. Row P04 shows
-- your partner account identifier (ORGNAME.ACCOUNTNAME). Write it down: the
-- main account needs it to target the private listing.
-- Safe to re-run.
-- =============================================================================
USE ROLE ACCOUNTADMIN;

CREATE ROLE IF NOT EXISTS WS_DM_PARTNER_ROLE COMMENT = 'Data mesh workshop - external partner (consumer of a private listing)';
GRANT ROLE WS_DM_PARTNER_ROLE TO ROLE SYSADMIN;
EXECUTE IMMEDIATE $$
BEGIN
  EXECUTE IMMEDIATE 'GRANT ROLE WS_DM_PARTNER_ROLE TO USER "' || CURRENT_USER() || '"';
  RETURN 'WS_DM_PARTNER_ROLE granted to ' || CURRENT_USER();
END;
$$;

CREATE WAREHOUSE IF NOT EXISTS WS_DM_PARTNER_WH
  WAREHOUSE_SIZE = XSMALL AUTO_SUSPEND = 60 AUTO_RESUME = TRUE INITIALLY_SUSPENDED = TRUE
  COMMENT = 'Data mesh workshop - partner XSMALL warehouse';
GRANT USAGE ON WAREHOUSE WS_DM_PARTNER_WH TO ROLE WS_DM_PARTNER_ROLE;

-- The partner role may mount listings shared with this account.
GRANT IMPORT SHARE ON ACCOUNT TO ROLE WS_DM_PARTNER_ROLE;
GRANT CREATE DATABASE ON ACCOUNT TO ROLE WS_DM_PARTNER_ROLE;

-- CHECKPOINT 2
USE WAREHOUSE WS_DM_PARTNER_WH;
EXECUTE IMMEDIATE $$
DECLARE
  n_role INTEGER; n_wh INTEGER; res RESULTSET;
BEGIN
  SHOW ROLES LIKE 'WS_DM_PARTNER_ROLE';
  SELECT COUNT(*) INTO :n_role FROM TABLE(RESULT_SCAN(LAST_QUERY_ID()));
  SHOW WAREHOUSES LIKE 'WS_DM_PARTNER_WH';
  SELECT COUNT(*) INTO :n_wh FROM TABLE(RESULT_SCAN(LAST_QUERY_ID()));
  res := (
    SELECT 'P01' AS CHECK_ID, 'Partner role WS_DM_PARTNER_ROLE exists' AS CHECK_NAME, :n_role::VARCHAR AS ACTUAL, IFF(:n_role = 1, 'PASS', 'FAIL') AS STATUS
    UNION ALL SELECT 'P02', 'Partner warehouse WS_DM_PARTNER_WH exists', :n_wh::VARCHAR, IFF(:n_wh = 1, 'PASS', 'FAIL')
    UNION ALL SELECT 'P03', 'Region (must match the main account)', CURRENT_REGION(), 'PASS'
    UNION ALL SELECT 'P04', 'Partner account identifier (write this down)', CURRENT_ORGANIZATION_NAME() || '.' || CURRENT_ACCOUNT_NAME(), 'PASS'
    ORDER BY 1);
  RETURN TABLE(res);
END;
$$;
