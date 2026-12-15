-- =============================================================================
-- Readiness check - main account
-- =============================================================================
-- Run as ACCOUNTADMIN after 01_setup.sql. Prints ONE table; every row must be PASS.
-- Each check runs on its own, so a missing object shows up as a named FAIL
-- instead of stopping the script.
--
--   R01 Workshop roles exist                       none missing
--   R02 Workshop warehouse WS_DM_WH exists         1
--   R03 SAP snapshot rows (bronze)                 50|26|120|23
--   R04 External + GNN rows (bronze)               150|9|12|86|381|10
--   R05 Gold dynamic tables exist                  none missing
--   R06 Gold dynamic tables refreshed              none failed
--   R07 Gold row counts                            50|35|50
--   R08 Checkpoint: HIGH+CRITICAL share of open PO value (%)   13.33
--   R09 Checkpoint: HIGH+CRITICAL open PO value    4939484.84
--   R10 Finance cannot read bronze, silver or gold bronze=DENIED;silver=DENIED;gold=DENIED
--   R11 Legacy report view carried over            1
--   R00 OVERALL                                    11/11 PASS
-- =============================================================================
USE ROLE ACCOUNTADMIN;
USE WAREHOUSE WS_DM_WH;

EXECUTE IMMEDIATE $$
DECLARE
  checks ARRAY DEFAULT ARRAY_CONSTRUCT(
    ARRAY_CONSTRUCT('R01', 'Workshop roles exist', 'none missing',
      'SHOW ROLES LIKE ''WS_%'' ->> SELECT COALESCE(NULLIF(LISTAGG(e.VALUE::VARCHAR, '', ''), ''''), ''none missing'') FROM TABLE(FLATTEN(ARRAY_CONSTRUCT(''WS_PROCUREMENT_PROVIDER'', ''WS_RISK_PROVIDER'', ''WS_FINANCE_CONSUMER'', ''WS_DATA_GOVERNOR'', ''WS_DM_ADMIN_ROLE''))) e WHERE e.VALUE::VARCHAR NOT IN (SELECT "name" FROM $1)'),
    ARRAY_CONSTRUCT('R02', 'Workshop warehouse WS_DM_WH exists', '1',
      'SHOW WAREHOUSES LIKE ''WS_DM_WH'' ->> SELECT COUNT(*)::VARCHAR FROM $1'),
    ARRAY_CONSTRUCT('R03', 'SAP snapshot rows: vendors|materials|POs|BOM', '50|26|120|23',
      'SELECT (SELECT COUNT(*) FROM S4_ZVENDORINFO_DP_DELTA_SHARING_V1."s4_zvendorinfo_dp_srv:v1"."s4custom_vendors") || ''|'' || (SELECT COUNT(*) FROM S4_ZMATERIALS_DP_DELTA_SHARING_V1."s4_zmaterials_dp_srv:v1"."s4custom_materials") || ''|'' || (SELECT COUNT(*) FROM S4_ZPURCHASEORDERS_DP_DELTA_SHARING_V1."s4_zpurchaseorders_dp_srv:v1"."s4custom_purchase_orders") || ''|'' || (SELECT COUNT(*) FROM S4_ZBILLOFMATERIALS_DP_DELTA_SHARING_V1."s4_zbillofmaterials_dp_srv:v1"."s4custom_billofmaterials")'),
    ARRAY_CONSTRUCT('R04', 'External + GNN rows: trade|regions|contracts|scores|links|bottlenecks', '150|9|12|86|381|10',
      'SELECT (SELECT COUNT(*) FROM WS_DM_EXTERNAL.RAW.TRADE_DATA_EXTERNAL) || ''|'' || (SELECT COUNT(*) FROM WS_DM_EXTERNAL.RAW.REGIONS_EXTERNAL) || ''|'' || (SELECT COUNT(*) FROM WS_DM_EXTERNAL.RAW.CUSTOMER_CONTRACTS) || ''|'' || (SELECT COUNT(*) FROM WS_DM_RISK.BRONZE.RISK_SCORES_PREDICTIONS) || ''|'' || (SELECT COUNT(*) FROM WS_DM_RISK.BRONZE.SUPPLIER_LINKS_PREDICTIONS) || ''|'' || (SELECT COUNT(*) FROM WS_DM_RISK.BRONZE.BOTTLENECKS_PREDICTIONS)'),
    ARRAY_CONSTRUCT('R05', 'Gold dynamic tables exist', 'none missing',
      'SHOW DYNAMIC TABLES IN ACCOUNT ->> SELECT COALESCE(NULLIF(LISTAGG(e.VALUE::VARCHAR, '', ''), ''''), ''none missing'') FROM TABLE(FLATTEN(ARRAY_CONSTRUCT(''WS_DM_PROCUREMENT.GOLD.SUPPLIER_MASTER'', ''WS_DM_PROCUREMENT.GOLD.OPEN_PURCHASE_ORDERS'', ''WS_DM_RISK.GOLD.SUPPLIER_RISK''))) e WHERE e.VALUE::VARCHAR NOT IN (SELECT "database_name" || ''.'' || "schema_name" || ''.'' || "name" FROM $1)'),
    ARRAY_CONSTRUCT('R06', 'Gold dynamic tables refreshed', 'none failed',
      'SHOW DYNAMIC TABLES IN ACCOUNT ->> SELECT COALESCE(NULLIF(LISTAGG(IFF("data_timestamp" IS NULL OR "scheduling_state" <> ''ACTIVE'', "name" || '' ('' || "scheduling_state" || '')'', NULL), '', ''), ''''), ''none failed'') FROM $1 WHERE "database_name" IN (''WS_DM_PROCUREMENT'', ''WS_DM_RISK'') AND "schema_name" = ''GOLD'''),
    ARRAY_CONSTRUCT('R07', 'Gold rows: supplier master|open POs|supplier risk', '50|35|50',
      'SELECT (SELECT COUNT(*) FROM WS_DM_PROCUREMENT.GOLD.SUPPLIER_MASTER) || ''|'' || (SELECT COUNT(*) FROM WS_DM_PROCUREMENT.GOLD.OPEN_PURCHASE_ORDERS) || ''|'' || (SELECT COUNT(*) FROM WS_DM_RISK.GOLD.SUPPLIER_RISK)'),
    ARRAY_CONSTRUCT('R08', 'Checkpoint: HIGH+CRITICAL share of open PO value (%)', '13.33',
      'SELECT TO_VARCHAR(ROUND(100 * SUM(IFF(r.RISK_CATEGORY IN (''HIGH'', ''CRITICAL''), o.ORDER_VALUE, 0)) / SUM(o.ORDER_VALUE), 2), ''FM999990.00'') FROM WS_DM_PROCUREMENT.GOLD.OPEN_PURCHASE_ORDERS o LEFT JOIN WS_DM_RISK.GOLD.SUPPLIER_RISK r ON o.VENDOR_ID = r.VENDOR_ID'),
    ARRAY_CONSTRUCT('R09', 'Checkpoint: HIGH+CRITICAL open PO value', '4939484.84',
      'SELECT TO_VARCHAR(SUM(o.ORDER_VALUE), ''FM9999999999990.00'') FROM WS_DM_PROCUREMENT.GOLD.OPEN_PURCHASE_ORDERS o JOIN WS_DM_RISK.GOLD.SUPPLIER_RISK r ON o.VENDOR_ID = r.VENDOR_ID WHERE r.RISK_CATEGORY IN (''HIGH'', ''CRITICAL'')'),
    ARRAY_CONSTRUCT('R10', 'Finance cannot read bronze, silver or gold', 'bronze=DENIED;silver=DENIED;gold=DENIED',
      'CALL WS_DM_ADMIN.SETUP.PROBE_FINANCE_ACCESS()'),
    ARRAY_CONSTRUCT('R11', 'Legacy report view VW_SUPPLIER_RISK carried over', '1',
      'SHOW VIEWS LIKE ''VW_SUPPLIER_RISK'' IN SCHEMA WS_DM_ADMIN.LEGACY_REPORTS ->> SELECT COUNT(*)::VARCHAR FROM $1'));
  chk ARRAY;
  cid VARCHAR; cname VARCHAR; expected VARCHAR; stmt VARCHAR;
  actual VARCHAR;
  passed INTEGER DEFAULT 0;
  res RESULTSET;
BEGIN
  CREATE OR REPLACE TEMPORARY TABLE WS_DM_ADMIN.SETUP.READINESS_RESULT (CHECK_ID VARCHAR, CHECK_NAME VARCHAR, EXPECTED VARCHAR, ACTUAL VARCHAR, STATUS VARCHAR);
  FOR i IN 0 TO ARRAY_SIZE(:checks) - 1 DO
    chk := checks[i];
    cid := chk[0]; cname := chk[1]; expected := chk[2]; stmt := chk[3];
    BEGIN
      EXECUTE IMMEDIATE :stmt;
      SELECT $1::VARCHAR INTO :actual FROM TABLE(RESULT_SCAN(LAST_QUERY_ID()));
    EXCEPTION
      WHEN OTHER THEN actual := 'ERROR: ' || LEFT(SQLERRM, 200);
    END;
    INSERT INTO WS_DM_ADMIN.SETUP.READINESS_RESULT
      SELECT :cid, :cname, :expected, :actual, IFF(:actual = :expected, 'PASS', 'FAIL');
    IF (actual = expected) THEN passed := passed + 1; END IF;
  END FOR;
  INSERT INTO WS_DM_ADMIN.SETUP.READINESS_RESULT
    SELECT 'R00', 'OVERALL', ARRAY_SIZE(:checks) || '/' || ARRAY_SIZE(:checks) || ' PASS',
           :passed || '/' || ARRAY_SIZE(:checks) || ' PASS', IFF(:passed = ARRAY_SIZE(:checks), 'PASS', 'FAIL');
  res := (SELECT * FROM WS_DM_ADMIN.SETUP.READINESS_RESULT ORDER BY CHECK_ID = 'R00', CHECK_ID);
  RETURN TABLE(res);
END;
$$;
