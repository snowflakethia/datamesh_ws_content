-- =============================================================================
-- 91 - Reset to the start of the 90-minute session (after a rehearsal)
-- =============================================================================
-- Run as ACCOUNTADMIN (docs/PREWORK_GUIDE.md, Part B step 12).
-- Undoes Lab 3 only, so the session starts where the hands-on begins:
--   Labs 1 and 2 stay built (three products, three listings),
--   Finance loses its access to the three listings and its own product,
--   the CFO dashboard shows 12.98% and "Not yet available" again.
-- CHECKPOINT (result of the LAST statement): FINANCE_PRODUCT 0, FINANCE_LISTING 0,
-- PROBE bronze=DENIED;silver=DENIED;gold=DENIED. Safe to re-run.
-- =============================================================================
USE ROLE ACCOUNTADMIN;
USE SECONDARY ROLES NONE;
USE WAREHOUSE WS_DM_WH;

-- 1. Finance's own listing and share (Lab 3 Part D)
EXECUTE IMMEDIATE $$
BEGIN
  SHOW LISTINGS LIKE 'DP_FINANCIAL_EXPOSURE_V1';
  LET n INTEGER := (SELECT COUNT(*) FROM TABLE(RESULT_SCAN(LAST_QUERY_ID())) WHERE "state" = 'PUBLISHED');
  IF (n > 0) THEN
    ALTER LISTING DP_FINANCIAL_EXPOSURE_V1 UNPUBLISH;
  END IF;
  DROP LISTING IF EXISTS DP_FINANCIAL_EXPOSURE_V1;
  RETURN 'Finance listing removed';
END;
$$;
DROP SHARE IF EXISTS DP_FINANCIAL_EXPOSURE_V1_ORG_SHARE;

-- 2. Finance's product (Lab 3 Part C)
DROP VIEW IF EXISTS WS_DM_FINANCE.GOLD.DP_FINANCIAL_EXPOSURE_V1;

-- 3. Finance's access to the three source listings (Lab 3 Part A), removed by each owner
USE ROLE WS_PROCUREMENT_PROVIDER;
CALL WS_DM_GOVERNANCE.STANDARDS.SET_ORG_LISTING_ACCESS('DP_SUPPLIER_MASTER_V1', 'WS_FINANCE_CONSUMER', FALSE);
CALL WS_DM_GOVERNANCE.STANDARDS.SET_ORG_LISTING_ACCESS('DP_OPEN_PURCHASE_ORDERS_V1', 'WS_FINANCE_CONSUMER', FALSE);
USE ROLE WS_RISK_PROVIDER;
CALL WS_DM_GOVERNANCE.STANDARDS.SET_ORG_LISTING_ACCESS('DP_SUPPLIER_RISK_V1', 'WS_FINANCE_CONSUMER', FALSE);

-- CHECKPOINT
USE ROLE ACCOUNTADMIN;
SHOW LISTINGS LIKE 'DP_FINANCIAL_EXPOSURE_V1';
SELECT (SELECT COUNT(*) FROM WS_DM_FINANCE.INFORMATION_SCHEMA.VIEWS WHERE TABLE_NAME = 'DP_FINANCIAL_EXPOSURE_V1') AS FINANCE_PRODUCT,
       (SELECT COUNT(*) FROM TABLE(RESULT_SCAN(LAST_QUERY_ID())))                                                  AS FINANCE_LISTING;
CALL WS_DM_ADMIN.SETUP.PROBE_FINANCE_ACCESS();
USE SECONDARY ROLES ALL;
