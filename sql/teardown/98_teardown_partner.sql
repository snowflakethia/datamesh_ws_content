-- =============================================================================
-- Teardown - PARTNER account
-- =============================================================================
-- Run as ACCOUNTADMIN in the partner account (copy and paste, then Run All).
-- Drops any database mounted from the workshop's private listing, then the
-- partner role and warehouse. The last statement must show 0 remaining.
-- =============================================================================
USE ROLE ACCOUNTADMIN;

EXECUTE IMMEDIATE $$
DECLARE
  dropped VARCHAR DEFAULT '';
BEGIN
  SHOW DATABASES LIKE 'WS_DM_%';
  LET dbs RESULTSET := (SELECT "name" AS N FROM TABLE(RESULT_SCAN(LAST_QUERY_ID())));
  LET c CURSOR FOR dbs;
  FOR r IN c DO
    EXECUTE IMMEDIATE 'DROP DATABASE IF EXISTS "' || r.N || '"';
    dropped := dropped || r.N || '; ';
  END FOR;
  RETURN 'Dropped databases: ' || IFF(dropped = '', 'none', dropped);
END;
$$;

DROP WAREHOUSE IF EXISTS WS_DM_PARTNER_WH;
DROP ROLE IF EXISTS WS_DM_PARTNER_ROLE;

SHOW DATABASES LIKE 'WS_DM_%';
SELECT 'databases' AS OBJECT_TYPE, COUNT(*) AS REMAINING FROM TABLE(RESULT_SCAN(LAST_QUERY_ID()));
