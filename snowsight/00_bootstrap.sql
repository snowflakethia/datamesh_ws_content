-- =============================================================================
-- STEP 0 - Bootstrap: connect your MAIN account to the workshop GitHub repository
-- =============================================================================
-- HOW TO RUN (the only file you copy by hand in the main account):
--   1. Open https://raw.githubusercontent.com/snowflakethia/datamesh_ws_content/main/snowsight/00_bootstrap.sql
--      and copy everything (Ctrl/Cmd + A, Ctrl/Cmd + C).
--   2. In Snowsight: Workspaces > My Workspace > + Add new > SQL File. Paste.
--   3. Set the role to ACCOUNTADMIN (no warehouse needed) and select Run All.
--
-- What it creates (removed again by 99_remove_setup.sql):
--   API integration WS_DM_GIT_API_INTEGRATION   read access to the public GitHub repo
--   Database        WS_DM_ADMIN                  platform admin database
--   Git repository  WS_DM_ADMIN.GIT.DATAMESH_WS_CONTENT
--
-- CHECKPOINT 0 (result of the LAST statement): 4 rows, the 4 SAP CSV files
--   s4custom_billofmaterials.csv, s4custom_materials.csv,
--   s4custom_purchase_orders.csv, s4custom_vendors.csv
-- Safe to re-run: it fetches the latest version of the repository.
-- =============================================================================
USE ROLE ACCOUNTADMIN;

CREATE API INTEGRATION IF NOT EXISTS WS_DM_GIT_API_INTEGRATION
  API_PROVIDER = git_https_api
  API_ALLOWED_PREFIXES = ('https://github.com/snowflakethia/')
  ENABLED = TRUE
  COMMENT = 'Data mesh workshop - read access to the public GitHub repository';

CREATE DATABASE IF NOT EXISTS WS_DM_ADMIN
  COMMENT = 'Data mesh workshop - platform admin: Git repo, file stage, setup registry';
CREATE SCHEMA IF NOT EXISTS WS_DM_ADMIN.GIT COMMENT = 'Git repository clone of datamesh_ws_content';

CREATE GIT REPOSITORY IF NOT EXISTS WS_DM_ADMIN.GIT.DATAMESH_WS_CONTENT
  API_INTEGRATION = WS_DM_GIT_API_INTEGRATION
  ORIGIN = 'https://github.com/snowflakethia/datamesh_ws_content.git'
  COMMENT = 'Data mesh workshop content (Part 1)';

ALTER GIT REPOSITORY WS_DM_ADMIN.GIT.DATAMESH_WS_CONTENT FETCH;

-- CHECKPOINT 0: expect exactly 4 CSV files.
LIST @WS_DM_ADMIN.GIT.DATAMESH_WS_CONTENT/branches/main/data/sap/;
