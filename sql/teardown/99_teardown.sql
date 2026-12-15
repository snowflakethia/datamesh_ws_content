-- =============================================================================
-- Teardown - main account: remove everything the workshop created
-- =============================================================================
-- Run as ACCOUNTADMIN. Safe to run more than once, and on a partly set-up account.
-- The four S4_Z* SAP snapshot databases are dropped ONLY if this workshop
-- created them (WS_DM_ADMIN.SETUP.REGISTRY). If they existed before, for example
-- from the sap_ws_202611 workshop, they are left in place.
-- The last statement prints what is left; every count must be 0.
-- =============================================================================
USE ROLE ACCOUNTADMIN;

EXECUTE IMMEDIATE $$
DECLARE
  dropped VARCHAR DEFAULT '';
  kept VARCHAR DEFAULT '';
  has_registry INTEGER;
BEGIN
  -- 1. Listings and shares created in the labs (names start with DP_ or WS_DM_)
  SHOW LISTINGS;
  LET lst RESULTSET := (SELECT "name" AS N, "state" AS S FROM TABLE(RESULT_SCAN(LAST_QUERY_ID()))
                        WHERE "name" LIKE 'DP_%' OR "name" LIKE 'WS_DM_%');
  LET c1 CURSOR FOR lst;
  FOR r IN c1 DO
    IF (r.S = 'PUBLISHED') THEN
      EXECUTE IMMEDIATE 'ALTER LISTING "' || r.N || '" UNPUBLISH';
    END IF;
    EXECUTE IMMEDIATE 'DROP LISTING IF EXISTS "' || r.N || '"';
    dropped := dropped || 'listing ' || r.N || '; ';
  END FOR;

  SHOW SHARES;
  LET shr RESULTSET := (SELECT "name" AS N FROM TABLE(RESULT_SCAN(LAST_QUERY_ID()))
                        WHERE "kind" = 'OUTBOUND' AND ("name" LIKE 'DP_%' OR "name" LIKE 'WS_DM_%'));
  LET c2 CURSOR FOR shr;
  FOR r IN c2 DO
    EXECUTE IMMEDIATE 'DROP SHARE IF EXISTS "' || r.N || '"';
    dropped := dropped || 'share ' || r.N || '; ';
  END FOR;

  -- 2. SAP snapshot databases: only the ones setup created
  SELECT COUNT(*) INTO :has_registry FROM WS_DM_ADMIN.INFORMATION_SCHEMA.TABLES
    WHERE TABLE_SCHEMA = 'SETUP' AND TABLE_NAME = 'REGISTRY';
  IF (has_registry = 1) THEN
    LET reg RESULTSET := (SELECT OBJECT_NAME AS N, CREATED_BY_SETUP AS C FROM WS_DM_ADMIN.SETUP.REGISTRY
                          WHERE OBJECT_TYPE = 'DATABASE');
    LET c3 CURSOR FOR reg;
    FOR r IN c3 DO
      IF (r.C) THEN
        EXECUTE IMMEDIATE 'DROP DATABASE IF EXISTS ' || r.N;
        dropped := dropped || r.N || '; ';
      ELSE
        kept := kept || r.N || '; ';
      END IF;
    END FOR;
  END IF;

  RETURN 'Dropped: ' || IFF(dropped = '', 'none', dropped) || ' Kept (existed before the workshop): ' || IFF(kept = '', 'none', kept);
EXCEPTION
  WHEN OTHER THEN
    RETURN 'Partial teardown (' || SQLERRM || '). Dropped so far: ' || dropped || ' Continue with the statements below.';
END;
$$;

-- 3. Any other WS_DM_ database (for example the Marketplace database mounted in Lab 4)
EXECUTE IMMEDIATE $$
DECLARE
  dropped VARCHAR DEFAULT '';
BEGIN
  SHOW DATABASES LIKE 'WS_DM_%';
  LET dbs RESULTSET := (SELECT "name" AS N FROM TABLE(RESULT_SCAN(LAST_QUERY_ID()))
                        WHERE "name" NOT IN ('WS_DM_ADMIN', 'WS_DM_FINANCE', 'WS_DM_RISK', 'WS_DM_PROCUREMENT', 'WS_DM_EXTERNAL', 'WS_DM_GOVERNANCE'));
  LET c CURSOR FOR dbs;
  FOR r IN c DO
    EXECUTE IMMEDIATE 'DROP DATABASE IF EXISTS "' || r.N || '"';
    dropped := dropped || r.N || '; ';
  END FOR;
  RETURN 'Other workshop databases dropped: ' || IFF(dropped = '', 'none', dropped);
END;
$$;

-- 4. Workshop databases, warehouse, roles and Git integration
DROP DATABASE IF EXISTS WS_DM_FINANCE;
DROP DATABASE IF EXISTS WS_DM_RISK;
DROP DATABASE IF EXISTS WS_DM_PROCUREMENT;
DROP DATABASE IF EXISTS WS_DM_EXTERNAL;
DROP DATABASE IF EXISTS WS_DM_GOVERNANCE;
DROP DATABASE IF EXISTS WS_DM_ADMIN;
DROP WAREHOUSE IF EXISTS WS_DM_WH;
DROP ROLE IF EXISTS WS_PROCUREMENT_PROVIDER;
DROP ROLE IF EXISTS WS_RISK_PROVIDER;
DROP ROLE IF EXISTS WS_FINANCE_CONSUMER;
DROP ROLE IF EXISTS WS_DATA_GOVERNOR;
DROP ROLE IF EXISTS WS_DM_ADMIN_ROLE;
DROP INTEGRATION IF EXISTS WS_DM_GIT_API_INTEGRATION;

-- 5. What is left (every count must be 0). The Git workspace in Snowsight is
--    personal: remove it by hand (Workspaces > datamesh_ws_content > ... > Delete).
SHOW DATABASES LIKE 'WS_DM_%';
SELECT 'databases' AS OBJECT_TYPE, COUNT(*) AS REMAINING FROM TABLE(RESULT_SCAN(LAST_QUERY_ID()));
