-- =============================================================================
-- Lab progress check - main account
-- =============================================================================
-- Run as ACCOUNTADMIN at any time. One row per lab milestone. A lab you have
-- not done yet shows TODO, a lab you have done must show PASS.
--   L1  Lab 1  three DP_*_V1 products are COMPLIANT
--   L2  Lab 2  three organisational listings published, one share each
--   L3a Lab 3  Finance has access to the three listings
--   L3b Lab 3  DP_FINANCIAL_EXPOSURE_V1 is COMPLIANT
--   L3c Lab 3  checkpoint through Finance's own listing: 13.33
--   L4  Lab 4  a Snowflake Marketplace database is mounted
--   L5  Lab 5  every DP_* product in the account is COMPLIANT
--   L6  Lab 6  DP_MATERIAL_RISK_V1 is COMPLIANT
--   LX  Optional  private listing for the partner account is published
-- =============================================================================
USE ROLE ACCOUNTADMIN;
USE WAREHOUSE WS_DM_WH;

EXECUTE IMMEDIATE $$
DECLARE
  res RESULTSET;
  v VARCHAR;
  n INTEGER;
  products ARRAY DEFAULT ARRAY_CONSTRUCT('WS_DM_PROCUREMENT.GOLD.DP_SUPPLIER_MASTER_V1',
    'WS_DM_PROCUREMENT.GOLD.DP_OPEN_PURCHASE_ORDERS_V1', 'WS_DM_RISK.GOLD.DP_SUPPLIER_RISK_V1');
  p VARCHAR;
  compliant INTEGER DEFAULT 0;
BEGIN
  CREATE OR REPLACE TEMPORARY TABLE WS_DM_ADMIN.SETUP.PROGRESS_RESULT (CHECK_ID VARCHAR, MILESTONE VARCHAR, EXPECTED VARCHAR, ACTUAL VARCHAR, STATUS VARCHAR);

  -- L1
  FOR i IN 0 TO ARRAY_SIZE(:products) - 1 DO
    p := products[i];
    BEGIN
      CALL WS_DM_GOVERNANCE.STANDARDS.CHECK_PRODUCT(:p);
      SELECT MAX(IFF(CHECK_ID = 'S00', STATUS, NULL)) INTO :v FROM TABLE(RESULT_SCAN(LAST_QUERY_ID()));
      IF (v = 'COMPLIANT') THEN compliant := compliant + 1; END IF;
    EXCEPTION WHEN OTHER THEN NULL;
    END;
  END FOR;
  INSERT INTO WS_DM_ADMIN.SETUP.PROGRESS_RESULT SELECT 'L1', 'Lab 1: three products compliant', '3', :compliant::VARCHAR,
    IFF(:compliant = 3, 'PASS', IFF(:compliant = 0, 'TODO', 'FAIL'));

  -- L2
  SHOW LISTINGS LIKE 'DP_%';
  SELECT COUNT_IF("state" = 'PUBLISHED' AND "name" IN ('DP_SUPPLIER_MASTER_V1', 'DP_OPEN_PURCHASE_ORDERS_V1', 'DP_SUPPLIER_RISK_V1'))
    INTO :n FROM TABLE(RESULT_SCAN(LAST_QUERY_ID()));
  INSERT INTO WS_DM_ADMIN.SETUP.PROGRESS_RESULT SELECT 'L2', 'Lab 2: three organisational listings published', '3', :n::VARCHAR,
    IFF(:n = 3, 'PASS', IFF(:n = 0, 'TODO', 'FAIL'));

  -- L3a: Finance access, tested with Finance's own privileges
  BEGIN
    CALL WS_DM_ADMIN.SETUP.PROBE_FINANCE_LISTINGS();
    SELECT $1 INTO :v FROM TABLE(RESULT_SCAN(LAST_QUERY_ID()));
  EXCEPTION WHEN OTHER THEN v := 'probe missing';
  END;
  INSERT INTO WS_DM_ADMIN.SETUP.PROGRESS_RESULT SELECT 'L3a', 'Lab 3: Finance can query the three listings', '3 of 3', :v,
    IFF(:v = '3 of 3', 'PASS', IFF(:v = '0 of 3', 'TODO', 'FAIL'));

  -- L3b
  BEGIN
    CALL WS_DM_GOVERNANCE.STANDARDS.CHECK_PRODUCT('WS_DM_FINANCE.GOLD.DP_FINANCIAL_EXPOSURE_V1');
    SELECT MAX(IFF(CHECK_ID = 'S00', STATUS, NULL)) INTO :v FROM TABLE(RESULT_SCAN(LAST_QUERY_ID()));
  EXCEPTION WHEN OTHER THEN v := 'not built';
  END;
  INSERT INTO WS_DM_ADMIN.SETUP.PROGRESS_RESULT SELECT 'L3b', 'Lab 3: DP_FINANCIAL_EXPOSURE_V1 compliant', 'COMPLIANT', COALESCE(:v, 'not built'),
    IFF(:v = 'COMPLIANT', 'PASS', IFF(:v IS NULL OR :v = 'not built', 'TODO', 'FAIL'));

  -- L3c: the business checkpoint, read by Finance through its own listing
  BEGIN
    CALL WS_DM_ADMIN.SETUP.PROBE_FINANCE_EXPOSURE();
    SELECT $1 INTO :v FROM TABLE(RESULT_SCAN(LAST_QUERY_ID()));
  EXCEPTION WHEN OTHER THEN v := 'listing not published';
  END;
  INSERT INTO WS_DM_ADMIN.SETUP.PROGRESS_RESULT SELECT 'L3c', 'Lab 3: exposure % through Finance''s listing', '13.33', :v,
    IFF(:v = '13.33', 'PASS', IFF(:v = 'listing not published', 'TODO', 'FAIL'));

  -- L4
  SHOW DATABASES;
  SELECT COUNT_IF("kind" = 'IMPORTED DATABASE' AND "origin" ILIKE '%SNOWFLAKE_MANAGED$%' AND "name" <> 'SNOWFLAKE_SAMPLE_DATA')
    INTO :n FROM TABLE(RESULT_SCAN(LAST_QUERY_ID()));
  INSERT INTO WS_DM_ADMIN.SETUP.PROGRESS_RESULT SELECT 'L4', 'Lab 4: Marketplace database mounted', '1 or more', :n::VARCHAR, IFF(:n >= 1, 'PASS', 'TODO');

  -- L5
  BEGIN
    CALL WS_DM_GOVERNANCE.STANDARDS.CHECK_ALL_PRODUCTS();
    SELECT COUNT(*), COUNT_IF(VERDICT = 'COMPLIANT') INTO :n, :compliant FROM TABLE(RESULT_SCAN(LAST_QUERY_ID()));
  EXCEPTION WHEN OTHER THEN n := 0; compliant := 0;
  END;
  INSERT INTO WS_DM_ADMIN.SETUP.PROGRESS_RESULT SELECT 'L5', 'Lab 5: every DP_* product compliant', :n || ' of ' || :n, :compliant || ' of ' || :n,
    IFF(:n > 0 AND :n = :compliant, 'PASS', IFF(:n = 0, 'TODO', 'FAIL'));

  -- L6
  BEGIN
    CALL WS_DM_GOVERNANCE.STANDARDS.CHECK_PRODUCT('WS_DM_RISK.GOLD.DP_MATERIAL_RISK_V1');
    SELECT MAX(IFF(CHECK_ID = 'S00', STATUS, NULL)) INTO :v FROM TABLE(RESULT_SCAN(LAST_QUERY_ID()));
  EXCEPTION WHEN OTHER THEN v := NULL;
  END;
  INSERT INTO WS_DM_ADMIN.SETUP.PROGRESS_RESULT SELECT 'L6', 'Lab 6: DP_MATERIAL_RISK_V1 compliant', 'COMPLIANT', COALESCE(:v, 'not built'),
    IFF(:v = 'COMPLIANT', 'PASS', IFF(:v IS NULL, 'TODO', 'FAIL'));

  -- LX
  SHOW LISTINGS LIKE 'DP_OPEN_PURCHASE_ORDERS_V1_PARTNER';
  SELECT COUNT_IF("state" = 'PUBLISHED') INTO :n FROM TABLE(RESULT_SCAN(LAST_QUERY_ID()));
  INSERT INTO WS_DM_ADMIN.SETUP.PROGRESS_RESULT SELECT 'LX', 'Optional: private listing for the partner', '1', :n::VARCHAR, IFF(:n = 1, 'PASS', 'TODO');

  res := (SELECT * FROM WS_DM_ADMIN.SETUP.PROGRESS_RESULT ORDER BY CHECK_ID = 'LX', CHECK_ID);
  RETURN TABLE(res);
END;
$$;
