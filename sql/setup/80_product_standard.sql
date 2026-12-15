-- =============================================================================
-- Setup 80 - Self-service platform: product standard and publishing helpers
-- =============================================================================
-- The platform team gives every domain the same tools, so a domain can create,
-- check and publish a product without waiting for central IT:
--   WS_DM_GOVERNANCE.STANDARDS.CHECK_PRODUCT(<view>)
--       Checks one data product against the enterprise standard (Labs 1, 5, 6).
--   WS_DM_GOVERNANCE.STANDARDS.CHECK_ALL_PRODUCTS()
--       The governor's automated sweep of every DP_* view in the account (Lab 5).
--   WS_DM_GOVERNANCE.STANDARDS.SET_ORG_LISTING_ACCESS(<listing>, <role>, TRUE|FALSE)
--       Approves or revokes a role's access to a listing (Labs 3, 5).
--   WS_DM_GOVERNANCE.STANDARDS.PUBLISH_ORG_LISTING(<listing>, <share>, <manifest>)
--       Creates or replaces an organisational listing; {{ACCOUNT}} and {{REGION}}
--       in the manifest are replaced with this account's values (Labs 2, 3).
--   WS_DM_GOVERNANCE.STANDARDS.PUBLISH_PRIVATE_LISTING(<listing>, <share>, <account>, <title>, <description>)
--       Offers a share to one external account (optional External Sharing lab).
-- Plus the privileges domains need to create shares, contacts and listings.
-- Safe to re-run.
-- =============================================================================
USE ROLE ACCOUNTADMIN;

-- ---------- Privileges for self-service publishing and consumption
GRANT CREATE SHARE ON ACCOUNT                TO ROLE WS_PROCUREMENT_PROVIDER;
GRANT CREATE SHARE ON ACCOUNT                TO ROLE WS_RISK_PROVIDER;
GRANT CREATE SHARE ON ACCOUNT                TO ROLE WS_FINANCE_CONSUMER;
GRANT CREATE ORGANIZATION LISTING ON ACCOUNT TO ROLE WS_PROCUREMENT_PROVIDER;
GRANT CREATE ORGANIZATION LISTING ON ACCOUNT TO ROLE WS_RISK_PROVIDER;
GRANT CREATE ORGANIZATION LISTING ON ACCOUNT TO ROLE WS_FINANCE_CONSUMER;
GRANT CREATE LISTING ON ACCOUNT              TO ROLE WS_PROCUREMENT_PROVIDER;   -- external private listing (optional lab)
GRANT IMPORT ORGANIZATION LISTING ON ACCOUNT TO ROLE WS_FINANCE_CONSUMER;
GRANT IMPORT ORGANIZATION LISTING ON ACCOUNT TO ROLE WS_PROCUREMENT_PROVIDER;
GRANT IMPORT ORGANIZATION LISTING ON ACCOUNT TO ROLE WS_RISK_PROVIDER;
GRANT IMPORT ORGANIZATION LISTING ON ACCOUNT TO ROLE WS_DATA_GOVERNOR;

-- Lab scripts chain listing files from the Git repository after switching to a domain role,
-- so every domain role can read the workshop repository (read-only).
GRANT USAGE ON DATABASE WS_DM_ADMIN TO ROLE WS_PROCUREMENT_PROVIDER;
GRANT USAGE ON DATABASE WS_DM_ADMIN TO ROLE WS_RISK_PROVIDER;
GRANT USAGE ON DATABASE WS_DM_ADMIN TO ROLE WS_FINANCE_CONSUMER;
GRANT USAGE ON DATABASE WS_DM_ADMIN TO ROLE WS_DATA_GOVERNOR;
EXECUTE IMMEDIATE $$
BEGIN
  -- The Git repository exists only when 00_bootstrap.sql was run (the Snowsight path).
  GRANT USAGE ON SCHEMA WS_DM_ADMIN.GIT TO ROLE WS_PROCUREMENT_PROVIDER;
  GRANT USAGE ON SCHEMA WS_DM_ADMIN.GIT TO ROLE WS_RISK_PROVIDER;
  GRANT USAGE ON SCHEMA WS_DM_ADMIN.GIT TO ROLE WS_FINANCE_CONSUMER;
  GRANT USAGE ON SCHEMA WS_DM_ADMIN.GIT TO ROLE WS_DATA_GOVERNOR;
  GRANT READ ON GIT REPOSITORY WS_DM_ADMIN.GIT.DATAMESH_WS_CONTENT TO ROLE WS_PROCUREMENT_PROVIDER;
  GRANT READ ON GIT REPOSITORY WS_DM_ADMIN.GIT.DATAMESH_WS_CONTENT TO ROLE WS_RISK_PROVIDER;
  GRANT READ ON GIT REPOSITORY WS_DM_ADMIN.GIT.DATAMESH_WS_CONTENT TO ROLE WS_FINANCE_CONSUMER;
  GRANT READ ON GIT REPOSITORY WS_DM_ADMIN.GIT.DATAMESH_WS_CONTENT TO ROLE WS_DATA_GOVERNOR;
  RETURN 'Domain roles can read the workshop Git repository';
EXCEPTION WHEN OTHER THEN
  RETURN 'No Git repository (setup not run from Git): skipped';
END;
$$;

-- Contacts live in the governance standards schema; domains create and attach their own.
GRANT CREATE CONTACT ON SCHEMA WS_DM_GOVERNANCE.STANDARDS TO ROLE WS_PROCUREMENT_PROVIDER;
GRANT CREATE CONTACT ON SCHEMA WS_DM_GOVERNANCE.STANDARDS TO ROLE WS_RISK_PROVIDER;
GRANT CREATE CONTACT ON SCHEMA WS_DM_GOVERNANCE.STANDARDS TO ROLE WS_FINANCE_CONSUMER;
GRANT DATABASE ROLE SNOWFLAKE.CORE_VIEWER TO ROLE WS_PROCUREMENT_PROVIDER;
GRANT DATABASE ROLE SNOWFLAKE.CORE_VIEWER TO ROLE WS_RISK_PROVIDER;
GRANT DATABASE ROLE SNOWFLAKE.CORE_VIEWER TO ROLE WS_FINANCE_CONSUMER;
GRANT DATABASE ROLE SNOWFLAKE.CORE_VIEWER TO ROLE WS_DATA_GOVERNOR;

-- Risk Intelligence also reads the SAP material master and BOM (Lab 6: Material Risk).
GRANT USAGE ON DATABASE S4_ZMATERIALS_DP_DELTA_SHARING_V1 TO ROLE WS_RISK_PROVIDER;
GRANT USAGE ON SCHEMA S4_ZMATERIALS_DP_DELTA_SHARING_V1."s4_zmaterials_dp_srv:v1" TO ROLE WS_RISK_PROVIDER;
GRANT SELECT ON TABLE S4_ZMATERIALS_DP_DELTA_SHARING_V1."s4_zmaterials_dp_srv:v1"."s4custom_materials" TO ROLE WS_RISK_PROVIDER;
GRANT USAGE ON DATABASE S4_ZBILLOFMATERIALS_DP_DELTA_SHARING_V1 TO ROLE WS_RISK_PROVIDER;
GRANT USAGE ON SCHEMA S4_ZBILLOFMATERIALS_DP_DELTA_SHARING_V1."s4_zbillofmaterials_dp_srv:v1" TO ROLE WS_RISK_PROVIDER;
GRANT SELECT ON TABLE S4_ZBILLOFMATERIALS_DP_DELTA_SHARING_V1."s4_zbillofmaterials_dp_srv:v1"."s4custom_billofmaterials" TO ROLE WS_RISK_PROVIDER;

-- ---------- CHECK_PRODUCT: the enterprise data product standard, as code
-- Owner's rights (owned by ACCOUNTADMIN) so the same check works for every
-- domain and for the governor; it only reads metadata.
CREATE OR REPLACE PROCEDURE WS_DM_GOVERNANCE.STANDARDS.CHECK_PRODUCT(PRODUCT_VIEW VARCHAR)
RETURNS TABLE (CHECK_ID VARCHAR, STANDARD VARCHAR, ACTUAL VARCHAR, STATUS VARCHAR)
LANGUAGE SQL
COMMENT = 'Checks a DP_*_V<n> secure view against the enterprise data product standard (contract fields recorded in Horizon Catalog)'
EXECUTE AS OWNER
AS
$$
DECLARE
  db VARCHAR; sch VARCHAR; obj VARCHAR;
  v_secure VARCHAR; v_comment VARCHAR; n_cols INTEGER; n_cols_doc INTEGER;
  t_owner VARCHAR; t_domain VARCHAR; t_status VARCHAR;
  n_contact INTEGER; src VARCHAR; src_domain VARCHAR; n_dmf INTEGER; n_violated INTEGER; n_measured INTEGER;
  res RESULTSET;
BEGIN
  db  := SPLIT_PART(:PRODUCT_VIEW, '.', 1);
  sch := SPLIT_PART(:PRODUCT_VIEW, '.', 2);
  obj := SPLIT_PART(:PRODUCT_VIEW, '.', 3);
  CREATE OR REPLACE TEMPORARY TABLE WS_DM_GOVERNANCE.STANDARDS.CHECK_RESULT (CHECK_ID VARCHAR, STANDARD VARCHAR, ACTUAL VARCHAR, STATUS VARCHAR);

  -- S1 naming and S2 secure view
  INSERT INTO WS_DM_GOVERNANCE.STANDARDS.CHECK_RESULT
    SELECT 'S1', 'Name follows DP_<NAME>_V<n>', :obj, IFF(REGEXP_LIKE(:obj, '^DP_[A-Z0-9_]+_V[0-9]+$'), 'PASS', 'FAIL');
  BEGIN
    EXECUTE IMMEDIATE 'SHOW VIEWS LIKE ''' || obj || ''' IN SCHEMA ' || db || '.' || sch;
    SELECT MAX("is_secure")::VARCHAR, MAX("comment") INTO :v_secure, :v_comment FROM TABLE(RESULT_SCAN(LAST_QUERY_ID()));
  EXCEPTION WHEN OTHER THEN v_secure := NULL;
  END;
  INSERT INTO WS_DM_GOVERNANCE.STANDARDS.CHECK_RESULT
    SELECT 'S2', 'Published interface is a secure view', COALESCE(:v_secure, 'not found'), IFF(:v_secure = 'true', 'PASS', 'FAIL');
  -- S3 business description (purpose, grain, owner, freshness in the comment)
  INSERT INTO WS_DM_GOVERNANCE.STANDARDS.CHECK_RESULT
    SELECT 'S3', 'Description states grain, owner and refresh', LEFT(COALESCE(:v_comment, '(none)'), 80) || IFF(LENGTH(:v_comment) > 80, '...', ''),
           IFF(:v_comment ILIKE '%one row per%' AND :v_comment ILIKE '%owner%' AND :v_comment ILIKE '%refresh%', 'PASS', 'FAIL');
  -- S4 data dictionary: every column has a comment
  BEGIN
    EXECUTE IMMEDIATE 'SHOW COLUMNS IN VIEW ' || :PRODUCT_VIEW;
    SELECT COUNT(*), COUNT_IF(NULLIF("comment", '') IS NOT NULL) INTO :n_cols, :n_cols_doc FROM TABLE(RESULT_SCAN(LAST_QUERY_ID()));
  EXCEPTION WHEN OTHER THEN n_cols := 0; n_cols_doc := 0;
  END;
  INSERT INTO WS_DM_GOVERNANCE.STANDARDS.CHECK_RESULT
    SELECT 'S4', 'Every column is described (data dictionary)', :n_cols_doc || ' of ' || :n_cols, IFF(:n_cols > 0 AND :n_cols = :n_cols_doc, 'PASS', 'FAIL');
  -- S5 to S7 standard tags
  BEGIN
    t_owner  := SYSTEM$GET_TAG('WS_DM_GOVERNANCE.STANDARDS.DATA_OWNER', PRODUCT_VIEW, 'table');
    t_domain := SYSTEM$GET_TAG('WS_DM_GOVERNANCE.STANDARDS.DATA_DOMAIN', PRODUCT_VIEW, 'table');
    t_status := SYSTEM$GET_TAG('WS_DM_GOVERNANCE.STANDARDS.PRODUCT_STATUS', PRODUCT_VIEW, 'table');
  EXCEPTION WHEN OTHER THEN NULL;
  END;
  INSERT INTO WS_DM_GOVERNANCE.STANDARDS.CHECK_RESULT
    SELECT 'S5', 'Tag DATA_OWNER set', COALESCE(:t_owner, '(none)'), IFF(:t_owner IS NOT NULL, 'PASS', 'FAIL')
    UNION ALL SELECT 'S6', 'Tag DATA_DOMAIN set', COALESCE(:t_domain, '(none)'), IFF(:t_domain IS NOT NULL, 'PASS', 'FAIL')
    UNION ALL SELECT 'S7', 'Tag PRODUCT_STATUS set', COALESCE(:t_status, '(none)'), IFF(:t_status IS NOT NULL, 'PASS', 'FAIL');
  -- S8 steward contact
  BEGIN
    SELECT COUNT(*) INTO :n_contact FROM TABLE(SNOWFLAKE.CORE.GET_CONTACTS(:PRODUCT_VIEW, 'TABLE')) WHERE PURPOSE = 'STEWARD';
  EXCEPTION WHEN OTHER THEN n_contact := 0;
  END;
  INSERT INTO WS_DM_GOVERNANCE.STANDARDS.CHECK_RESULT
    SELECT 'S8', 'Steward contact in Horizon Catalog', :n_contact::VARCHAR, IFF(:n_contact > 0, 'PASS', 'FAIL');
  -- S9 quality: at least 2 checks with expectations on the gold source
  BEGIN
    -- Checks may sit on the product view itself, or on the gold table it reads (same database).
    SELECT COUNT(*) INTO :n_dmf
      FROM TABLE(INFORMATION_SCHEMA.DATA_METRIC_FUNCTION_REFERENCES(REF_ENTITY_NAME => :PRODUCT_VIEW, REF_ENTITY_DOMAIN => 'VIEW'))
      WHERE SCHEDULE_STATUS LIKE 'STARTED%';
    IF (n_dmf > 0) THEN
      src := PRODUCT_VIEW;
    ELSE
      SELECT MAX(SOURCE_OBJECT_DATABASE || '.' || SOURCE_OBJECT_SCHEMA || '.' || SOURCE_OBJECT_NAME) INTO :src
        FROM TABLE(SNOWFLAKE.CORE.GET_LINEAGE(:PRODUCT_VIEW, 'TABLE', 'UPSTREAM', 1))
        WHERE SOURCE_OBJECT_DATABASE = :db;
      SELECT COUNT(*) INTO :n_dmf
        FROM TABLE(INFORMATION_SCHEMA.DATA_METRIC_FUNCTION_REFERENCES(REF_ENTITY_NAME => :src, REF_ENTITY_DOMAIN => 'TABLE'))
        WHERE SCHEDULE_STATUS LIKE 'STARTED%';
    END IF;
  EXCEPTION WHEN OTHER THEN n_dmf := 0;
  END;
  INSERT INTO WS_DM_GOVERNANCE.STANDARDS.CHECK_RESULT
    SELECT 'S9', 'At least 2 scheduled quality checks on ' || COALESCE(:src, 'the gold source'), :n_dmf || ' checks', IFF(:n_dmf >= 2, 'PASS', 'FAIL');
  -- S10 latest quality results (information: a failing check is reported, not hidden)
  src_domain := IFF(src = PRODUCT_VIEW, 'VIEW', 'TABLE');
  BEGIN
    SELECT COUNT(*), COUNT_IF(EXPECTATION_VIOLATED) INTO :n_measured, :n_violated FROM (
      SELECT EXPECTATION_NAME, EXPECTATION_VIOLATED,
             ROW_NUMBER() OVER (PARTITION BY EXPECTATION_NAME ORDER BY MEASUREMENT_TIME DESC) AS RN
      FROM TABLE(SNOWFLAKE.LOCAL.DATA_QUALITY_MONITORING_EXPECTATION_STATUS(REF_ENTITY_NAME => :src, REF_ENTITY_DOMAIN => :src_domain)))
    WHERE RN = 1;
  EXCEPTION WHEN OTHER THEN n_measured := 0; n_violated := 0;
  END;
  INSERT INTO WS_DM_GOVERNANCE.STANDARDS.CHECK_RESULT
    SELECT 'S10', 'Latest quality results (expectations met)',
           IFF(:n_measured = 0, 'no results yet (wait 5 minutes)', (:n_measured - :n_violated) || ' of ' || :n_measured || ' met'),
           IFF(:n_measured = 0, 'PENDING', IFF(:n_violated = 0, 'PASS', 'WARN'));

  INSERT INTO WS_DM_GOVERNANCE.STANDARDS.CHECK_RESULT
    SELECT 'S00', 'OVERALL (S1 to S9 must pass)',
           (SELECT COUNT_IF(STATUS = 'PASS') FROM WS_DM_GOVERNANCE.STANDARDS.CHECK_RESULT WHERE CHECK_ID <> 'S10') || ' of 9 pass',
           IFF((SELECT COUNT_IF(STATUS <> 'PASS') FROM WS_DM_GOVERNANCE.STANDARDS.CHECK_RESULT WHERE CHECK_ID <> 'S10') = 0, 'COMPLIANT', 'NOT COMPLIANT');
  res := (SELECT * FROM WS_DM_GOVERNANCE.STANDARDS.CHECK_RESULT ORDER BY CHECK_ID = 'S00', TRY_TO_NUMBER(SUBSTR(CHECK_ID, 2)));
  RETURN TABLE(res);
END;
$$;

-- ---------- CHECK_ALL_PRODUCTS: the governor's automated sweep
CREATE OR REPLACE PROCEDURE WS_DM_GOVERNANCE.STANDARDS.CHECK_ALL_PRODUCTS()
RETURNS TABLE (PRODUCT VARCHAR, OWNER_TAG VARCHAR, CHECKS_PASSED VARCHAR, QUALITY VARCHAR, VERDICT VARCHAR)
LANGUAGE SQL
COMMENT = 'Runs CHECK_PRODUCT on every DP_* view in the workshop domain databases'
EXECUTE AS OWNER
AS
$$
DECLARE
  res RESULTSET;
BEGIN
  CREATE OR REPLACE TEMPORARY TABLE WS_DM_GOVERNANCE.STANDARDS.SWEEP_RESULT (PRODUCT VARCHAR, OWNER_TAG VARCHAR, CHECKS_PASSED VARCHAR, QUALITY VARCHAR, VERDICT VARCHAR);
  SHOW VIEWS LIKE 'DP_%' IN ACCOUNT;
  LET views RESULTSET := (SELECT "database_name" || '.' || "schema_name" || '.' || "name" AS FQN
                          FROM TABLE(RESULT_SCAN(LAST_QUERY_ID()))
                          WHERE "database_name" IN ('WS_DM_PROCUREMENT', 'WS_DM_RISK', 'WS_DM_FINANCE') ORDER BY 1);
  LET c CURSOR FOR views;
  FOR v IN c DO
    LET p VARCHAR := v.FQN;
    CALL WS_DM_GOVERNANCE.STANDARDS.CHECK_PRODUCT(:p);
    INSERT INTO WS_DM_GOVERNANCE.STANDARDS.SWEEP_RESULT
      SELECT :p,
             MAX(IFF(CHECK_ID = 'S5', ACTUAL, NULL)),
             MAX(IFF(CHECK_ID = 'S00', ACTUAL, NULL)),
             MAX(IFF(CHECK_ID = 'S10', ACTUAL, NULL)),
             MAX(IFF(CHECK_ID = 'S00', STATUS, NULL))
      FROM TABLE(RESULT_SCAN(LAST_QUERY_ID()));
  END FOR;
  res := (SELECT * FROM WS_DM_GOVERNANCE.STANDARDS.SWEEP_RESULT ORDER BY 1);
  RETURN TABLE(res);
END;
$$;

-- ---------- PUBLISH_ORG_LISTING: create or replace an organisational listing
-- Caller's rights: the calling domain role owns the share and the listing.
CREATE OR REPLACE PROCEDURE WS_DM_GOVERNANCE.STANDARDS.PUBLISH_ORG_LISTING(LISTING_NAME VARCHAR, SHARE_NAME VARCHAR, MANIFEST VARCHAR)
RETURNS VARCHAR
LANGUAGE SQL
COMMENT = 'Creates or replaces an organisational listing from a manifest. {{ACCOUNT}} and {{REGION}} are filled in for this account.'
EXECUTE AS CALLER
AS
$$
DECLARE
  m VARCHAR;
  n INTEGER;
BEGIN
  m := REPLACE(REPLACE(:MANIFEST, '{{ACCOUNT}}', CURRENT_ACCOUNT_NAME()), '{{REGION}}', 'PUBLIC.' || CURRENT_REGION());
  SHOW LISTINGS;
  SELECT COUNT(*) INTO :n FROM TABLE(RESULT_SCAN(LAST_QUERY_ID())) WHERE "name" = UPPER(:LISTING_NAME);
  IF (n = 0) THEN
    EXECUTE IMMEDIATE 'CREATE ORGANIZATION LISTING ' || LISTING_NAME || ' SHARE ' || SHARE_NAME || ' AS ''' || REPLACE(m, '''', '''''') || '''';
    RETURN 'Created and published organisational listing ' || UPPER(LISTING_NAME);
  ELSE
    EXECUTE IMMEDIATE 'ALTER LISTING ' || LISTING_NAME || ' AS ''' || REPLACE(m, '''', '''''') || '''';
    RETURN 'Updated organisational listing ' || UPPER(LISTING_NAME);
  END IF;
END;
$$;

-- ---------- SET_ORG_LISTING_ACCESS: approve (TRUE) or revoke (FALSE) a role's access
-- The SQL equivalent of approving a request in Internal sharing > Requests.
-- Caller's rights: only the listing owner can change it.
CREATE OR REPLACE PROCEDURE WS_DM_GOVERNANCE.STANDARDS.SET_ORG_LISTING_ACCESS(LISTING_NAME VARCHAR, ROLE_NAME VARCHAR, ALLOW BOOLEAN)
RETURNS VARCHAR
LANGUAGE SQL
COMMENT = 'Adds (ALLOW = TRUE) or removes (ALLOW = FALSE) a role in the access targets of an organisational listing in this account'
EXECUTE AS CALLER
AS
$$
DECLARE
  m VARCHAR;
  anchor VARCHAR;
  entry VARCHAR;
  block VARCHAR;
BEGIN
  EXECUTE IMMEDIATE 'DESCRIBE LISTING ' || LISTING_NAME;
  SELECT "manifest_yaml" INTO :m FROM TABLE(RESULT_SCAN(LAST_QUERY_ID()));
  anchor := '  access:\n  - account: "' || CURRENT_ACCOUNT_NAME() || '"\n    roles:\n';
  entry  := '    - "' || UPPER(ROLE_NAME) || '"\n';
  IF (POSITION(anchor IN m) = 0) THEN
    RETURN 'No access block for this account in ' || UPPER(LISTING_NAME) || '. Edit the listing in Snowsight instead.';
  END IF;
  block := SPLIT_PART(SUBSTR(m, POSITION(anchor IN m) + LENGTH(anchor)), '\n  discovery:', 1);
  IF (ALLOW) THEN
    IF (POSITION(entry IN block) > 0) THEN
      RETURN UPPER(ROLE_NAME) || ' already has access to ' || UPPER(LISTING_NAME);
    END IF;
    m := REPLACE(m, anchor, anchor || entry);
  ELSE
    IF (POSITION(entry IN block) = 0) THEN
      RETURN UPPER(ROLE_NAME) || ' has no access to ' || UPPER(LISTING_NAME);
    END IF;
    m := REPLACE(m, entry, '');
  END IF;
  EXECUTE IMMEDIATE 'ALTER LISTING ' || LISTING_NAME || ' AS ''' || REPLACE(m, '''', '''''') || '''';
  RETURN IFF(ALLOW, 'Access approved', 'Access revoked') || ': ' || UPPER(ROLE_NAME) || ' on ' || UPPER(LISTING_NAME) || '. Allow about a minute to take effect.';
END;
$$;

GRANT USAGE ON PROCEDURE WS_DM_GOVERNANCE.STANDARDS.CHECK_PRODUCT(VARCHAR)  TO ROLE WS_PROCUREMENT_PROVIDER;
GRANT USAGE ON PROCEDURE WS_DM_GOVERNANCE.STANDARDS.CHECK_PRODUCT(VARCHAR)  TO ROLE WS_RISK_PROVIDER;
GRANT USAGE ON PROCEDURE WS_DM_GOVERNANCE.STANDARDS.CHECK_PRODUCT(VARCHAR)  TO ROLE WS_FINANCE_CONSUMER;
GRANT USAGE ON PROCEDURE WS_DM_GOVERNANCE.STANDARDS.CHECK_PRODUCT(VARCHAR)  TO ROLE WS_DATA_GOVERNOR;
GRANT USAGE ON PROCEDURE WS_DM_GOVERNANCE.STANDARDS.CHECK_ALL_PRODUCTS()    TO ROLE WS_DATA_GOVERNOR;
GRANT USAGE ON PROCEDURE WS_DM_GOVERNANCE.STANDARDS.PUBLISH_ORG_LISTING(VARCHAR, VARCHAR, VARCHAR) TO ROLE WS_PROCUREMENT_PROVIDER;
GRANT USAGE ON PROCEDURE WS_DM_GOVERNANCE.STANDARDS.PUBLISH_ORG_LISTING(VARCHAR, VARCHAR, VARCHAR) TO ROLE WS_RISK_PROVIDER;
GRANT USAGE ON PROCEDURE WS_DM_GOVERNANCE.STANDARDS.PUBLISH_ORG_LISTING(VARCHAR, VARCHAR, VARCHAR) TO ROLE WS_FINANCE_CONSUMER;
GRANT USAGE ON PROCEDURE WS_DM_GOVERNANCE.STANDARDS.SET_ORG_LISTING_ACCESS(VARCHAR, VARCHAR, BOOLEAN) TO ROLE WS_PROCUREMENT_PROVIDER;
GRANT USAGE ON PROCEDURE WS_DM_GOVERNANCE.STANDARDS.SET_ORG_LISTING_ACCESS(VARCHAR, VARCHAR, BOOLEAN) TO ROLE WS_RISK_PROVIDER;
GRANT USAGE ON PROCEDURE WS_DM_GOVERNANCE.STANDARDS.SET_ORG_LISTING_ACCESS(VARCHAR, VARCHAR, BOOLEAN) TO ROLE WS_FINANCE_CONSUMER;

-- ---------- PUBLISH_PRIVATE_LISTING: offer a share to one external account
-- External sharing (optional lab). Platform rule 3: create, then publish.
-- Caller's rights: the calling domain role owns the share and the listing.
CREATE OR REPLACE PROCEDURE WS_DM_GOVERNANCE.STANDARDS.PUBLISH_PRIVATE_LISTING(
  LISTING_NAME VARCHAR, SHARE_NAME VARCHAR, TARGET_ACCOUNT VARCHAR, TITLE VARCHAR, DESCRIPTION VARCHAR)
RETURNS VARCHAR
LANGUAGE SQL
COMMENT = 'Creates and publishes a free private listing of a share for one account (ORGNAME.ACCOUNTNAME), or updates it'
EXECUTE AS CALLER
AS
$$
DECLARE
  m VARCHAR;
  n INTEGER;
BEGIN
  m := 'title: "' || REPLACE(TITLE, '"', '') || '"\n' ||
       'subtitle: "Private listing - external partner"\n' ||
       'description: "' || REPLACE(DESCRIPTION, '"', '') || '"\n' ||
       'listing_terms:\n  type: "OFFLINE"\n' ||
       'targets:\n  accounts: ["' || UPPER(TARGET_ACCOUNT) || '"]\n';
  SHOW LISTINGS;
  SELECT COUNT(*) INTO :n FROM TABLE(RESULT_SCAN(LAST_QUERY_ID())) WHERE "name" = UPPER(:LISTING_NAME);
  IF (n = 0) THEN
    EXECUTE IMMEDIATE 'CREATE EXTERNAL LISTING ' || LISTING_NAME || ' SHARE ' || SHARE_NAME || ' AS ''' || REPLACE(m, '''', '''''') || '''';
    EXECUTE IMMEDIATE 'ALTER LISTING ' || LISTING_NAME || ' PUBLISH';
    RETURN 'Created and published private listing ' || UPPER(LISTING_NAME) || ' for ' || UPPER(TARGET_ACCOUNT);
  ELSE
    EXECUTE IMMEDIATE 'ALTER LISTING ' || LISTING_NAME || ' AS ''' || REPLACE(m, '''', '''''') || '''';
    RETURN 'Updated private listing ' || UPPER(LISTING_NAME) || ' for ' || UPPER(TARGET_ACCOUNT);
  END IF;
END;
$$;
GRANT USAGE ON PROCEDURE WS_DM_GOVERNANCE.STANDARDS.PUBLISH_PRIVATE_LISTING(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR) TO ROLE WS_PROCUREMENT_PROVIDER;
GRANT USAGE ON PROCEDURE WS_DM_GOVERNANCE.STANDARDS.PUBLISH_PRIVATE_LISTING(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR) TO ROLE WS_RISK_PROVIDER;
