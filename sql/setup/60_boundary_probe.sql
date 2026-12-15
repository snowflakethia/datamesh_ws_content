-- =============================================================================
-- Setup 60 - Access-boundary probe used by the readiness check
-- =============================================================================
-- An owner's-rights procedure owned by WS_FINANCE_CONSUMER. It runs with
-- Finance's privileges only (no secondary roles), tries to read one bronze,
-- one silver and one gold object, and reports ALLOWED or DENIED for each.
-- Expected before Lab 3: bronze=DENIED;silver=DENIED;gold=DENIED
-- Safe to re-run.
-- =============================================================================
USE ROLE ACCOUNTADMIN;
GRANT USAGE ON DATABASE WS_DM_ADMIN TO ROLE WS_FINANCE_CONSUMER;
GRANT USAGE ON SCHEMA WS_DM_ADMIN.SETUP TO ROLE WS_FINANCE_CONSUMER;

CREATE OR REPLACE PROCEDURE WS_DM_ADMIN.SETUP.PROBE_FINANCE_ACCESS()
RETURNS VARCHAR
LANGUAGE SQL
COMMENT = 'Readiness check: what can WS_FINANCE_CONSUMER read? Owner''s rights, so no secondary roles apply.'
EXECUTE AS OWNER
AS
$$
DECLARE
  targets ARRAY DEFAULT ARRAY_CONSTRUCT(
    ARRAY_CONSTRUCT('bronze', 'S4_ZPURCHASEORDERS_DP_DELTA_SHARING_V1."s4_zpurchaseorders_dp_srv:v1"."s4custom_purchase_orders"'),
    ARRAY_CONSTRUCT('silver', 'WS_DM_PROCUREMENT.SILVER.PURCHASE_ORDERS'),
    ARRAY_CONSTRUCT('gold',   'WS_DM_PROCUREMENT.GOLD.OPEN_PURCHASE_ORDERS'));
  result VARCHAR DEFAULT '';
  outcome VARCHAR;
BEGIN
  FOR i IN 0 TO ARRAY_SIZE(:targets) - 1 DO
    BEGIN
      EXECUTE IMMEDIATE 'SELECT 1 FROM ' || targets[i][1]::VARCHAR || ' LIMIT 1';
      outcome := 'ALLOWED';
    EXCEPTION
      WHEN OTHER THEN outcome := 'DENIED';
    END;
    result := result || IFF(i > 0, ';', '') || targets[i][0]::VARCHAR || '=' || outcome;
  END FOR;
  RETURN result;
END;
$$;

GRANT OWNERSHIP ON PROCEDURE WS_DM_ADMIN.SETUP.PROBE_FINANCE_ACCESS() TO ROLE WS_FINANCE_CONSUMER REVOKE CURRENT GRANTS;
GRANT USAGE ON PROCEDURE WS_DM_ADMIN.SETUP.PROBE_FINANCE_ACCESS() TO ROLE ACCOUNTADMIN;
