-- =============================================================================
-- REMOVE - take the workshop out of your accounts
-- =============================================================================
-- MAIN account: run this file from the Git workspace as ACCOUNTADMIN (Run All).
--   It runs sql/teardown/99_teardown.sql. The SAP snapshot databases are dropped
--   only if this workshop created them.
--   The last result must show  databases | 0 .
--   Afterwards, delete the Git workspace by hand:
--   Workspaces > datamesh_ws_content > ... > Delete.
-- PARTNER account: copy and paste sql/teardown/98_teardown_partner.sql, Run All.
-- =============================================================================
USE ROLE ACCOUNTADMIN;
-- The teardown also drops WS_DM_ADMIN, which holds this Git repository. That is
-- fine: the file is read in full before it runs.
EXECUTE IMMEDIATE FROM @WS_DM_ADMIN.GIT.DATAMESH_WS_CONTENT/branches/main/sql/teardown/99_teardown.sql;
