-- =============================================================================
-- Setup 20 - Databases and schemas (one database per domain)
-- =============================================================================
-- Each domain owns its own medallion layers; there is no central medallion.
--
--   Bronze  S4_Z*_DP_DELTA_SHARING_V1   SAP BDC data products, used in place
--                                       (in production: BDC Connect catalog-linked
--                                       databases; here: standard snapshot copies)
--           WS_DM_EXTERNAL.RAW          trade, regional risk, supplier contracts
--           WS_DM_RISK.BRONZE           GNN model outputs
--   Silver  WS_DM_<DOMAIN>.SILVER       conformed views, private to the domain
--   Gold    WS_DM_<DOMAIN>.GOLD         dynamic tables; the only layer that can
--                                       become a data product
--
-- The four S4_Z* names are identical to the SAP BDC originals and to the
-- sap_ws_202611 workshop. If they already exist, setup reuses them read-only,
-- does not reload them, and teardown leaves them in place. The decision is
-- recorded in WS_DM_ADMIN.SETUP.REGISTRY.
-- Safe to re-run.
-- =============================================================================
USE ROLE ACCOUNTADMIN;

-- ---------- Admin database (created by 00_bootstrap.sql; repeated here so the
-- ---------- scripts also run without the Git bootstrap)
CREATE DATABASE IF NOT EXISTS WS_DM_ADMIN COMMENT = 'Data mesh workshop - platform admin: Git repo, file stage, setup registry';
CREATE SCHEMA IF NOT EXISTS WS_DM_ADMIN.GIT    COMMENT = 'Git repository clone of datamesh_ws_content';
CREATE SCHEMA IF NOT EXISTS WS_DM_ADMIN.FILES  COMMENT = 'Data files staged for loading';
CREATE SCHEMA IF NOT EXISTS WS_DM_ADMIN.SETUP  COMMENT = 'What setup created, so teardown removes only that';
CREATE SCHEMA IF NOT EXISTS WS_DM_ADMIN.LEGACY_REPORTS COMMENT = 'Pre-mesh central report views (carried over for the Part 2 discussion)';

CREATE STAGE IF NOT EXISTS WS_DM_ADMIN.FILES.DATA_STAGE COMMENT = 'CSV files copied from the Git repository before COPY INTO';
CREATE FILE FORMAT IF NOT EXISTS WS_DM_ADMIN.FILES.CSV_FORMAT
  TYPE = CSV FIELD_DELIMITER = ',' SKIP_HEADER = 1 FIELD_OPTIONALLY_ENCLOSED_BY = '"'
  NULL_IF = ('NULL', 'null', '') EMPTY_FIELD_AS_NULL = TRUE;

CREATE TABLE IF NOT EXISTS WS_DM_ADMIN.SETUP.REGISTRY (
  OBJECT_TYPE      VARCHAR,
  OBJECT_NAME      VARCHAR,
  CREATED_BY_SETUP BOOLEAN,
  RECORDED_AT      TIMESTAMP_LTZ DEFAULT CURRENT_TIMESTAMP()
) COMMENT = 'One row per shared-name object. CREATED_BY_SETUP = FALSE means it existed before this workshop and is left in place by teardown';

-- ---------- Bronze: SAP BDC snapshot databases (create only if absent)
EXECUTE IMMEDIATE $$
DECLARE
  dbs ARRAY DEFAULT ARRAY_CONSTRUCT(
    'S4_ZVENDORINFO_DP_DELTA_SHARING_V1', 'S4_ZMATERIALS_DP_DELTA_SHARING_V1',
    'S4_ZPURCHASEORDERS_DP_DELTA_SHARING_V1', 'S4_ZBILLOFMATERIALS_DP_DELTA_SHARING_V1');
  db VARCHAR;
  known INTEGER;
  present INTEGER;
  msg VARCHAR DEFAULT '';
BEGIN
  FOR i IN 0 TO ARRAY_SIZE(:dbs) - 1 DO
    db := dbs[i];
    SELECT COUNT(*) INTO :known FROM WS_DM_ADMIN.SETUP.REGISTRY
      WHERE OBJECT_TYPE = 'DATABASE' AND OBJECT_NAME = :db;
    IF (known = 0) THEN
      SELECT COUNT(*) INTO :present FROM SNOWFLAKE.INFORMATION_SCHEMA.DATABASES WHERE DATABASE_NAME = :db;
      IF (present = 0) THEN
        EXECUTE IMMEDIATE 'CREATE DATABASE ' || db || ' COMMENT = ''SNAPSHOT of SAP BDC data product (data mesh workshop)''';
        INSERT INTO WS_DM_ADMIN.SETUP.REGISTRY (OBJECT_TYPE, OBJECT_NAME, CREATED_BY_SETUP) VALUES ('DATABASE', :db, TRUE);
        msg := msg || db || ' created; ';
      ELSE
        INSERT INTO WS_DM_ADMIN.SETUP.REGISTRY (OBJECT_TYPE, OBJECT_NAME, CREATED_BY_SETUP) VALUES ('DATABASE', :db, FALSE);
        msg := msg || db || ' already existed, reused read-only; ';
      END IF;
    END IF;
  END FOR;
  RETURN IFF(msg = '', 'SAP snapshot databases already registered', msg);
END;
$$;

CREATE SCHEMA IF NOT EXISTS S4_ZVENDORINFO_DP_DELTA_SHARING_V1."s4_zvendorinfo_dp_srv:v1";
CREATE SCHEMA IF NOT EXISTS S4_ZMATERIALS_DP_DELTA_SHARING_V1."s4_zmaterials_dp_srv:v1";
CREATE SCHEMA IF NOT EXISTS S4_ZPURCHASEORDERS_DP_DELTA_SHARING_V1."s4_zpurchaseorders_dp_srv:v1";
CREATE SCHEMA IF NOT EXISTS S4_ZBILLOFMATERIALS_DP_DELTA_SHARING_V1."s4_zbillofmaterials_dp_srv:v1";

-- ---------- Bronze: external intelligence (raw, not owned by any domain yet)
CREATE DATABASE IF NOT EXISTS WS_DM_EXTERNAL COMMENT = 'Data mesh workshop - bronze: external trade, regional risk and contract data';
CREATE SCHEMA IF NOT EXISTS WS_DM_EXTERNAL.RAW COMMENT = 'Raw external data as received';

-- ---------- Domain databases, each owned by its domain role
CREATE DATABASE IF NOT EXISTS WS_DM_PROCUREMENT COMMENT = 'Data mesh workshop - Procurement domain';
CREATE DATABASE IF NOT EXISTS WS_DM_RISK        COMMENT = 'Data mesh workshop - Risk Intelligence domain';
CREATE DATABASE IF NOT EXISTS WS_DM_FINANCE     COMMENT = 'Data mesh workshop - Finance domain';
CREATE DATABASE IF NOT EXISTS WS_DM_GOVERNANCE  COMMENT = 'Data mesh workshop - Data Governance: standards, tags, quality checks';

GRANT OWNERSHIP ON DATABASE WS_DM_PROCUREMENT TO ROLE WS_PROCUREMENT_PROVIDER COPY CURRENT GRANTS;
GRANT OWNERSHIP ON DATABASE WS_DM_RISK        TO ROLE WS_RISK_PROVIDER        COPY CURRENT GRANTS;
GRANT OWNERSHIP ON DATABASE WS_DM_FINANCE     TO ROLE WS_FINANCE_CONSUMER     COPY CURRENT GRANTS;
GRANT OWNERSHIP ON DATABASE WS_DM_GOVERNANCE  TO ROLE WS_DATA_GOVERNOR        COPY CURRENT GRANTS;

-- Schemas are created by the owning role, so each domain owns its layers.
USE ROLE WS_PROCUREMENT_PROVIDER;
CREATE SCHEMA IF NOT EXISTS WS_DM_PROCUREMENT.SILVER COMMENT = 'Conformed SAP procurement data - private to Procurement';
CREATE SCHEMA IF NOT EXISTS WS_DM_PROCUREMENT.GOLD   COMMENT = 'Procurement gold dynamic tables - candidates for data products';

USE ROLE WS_RISK_PROVIDER;
CREATE SCHEMA IF NOT EXISTS WS_DM_RISK.BRONZE COMMENT = 'Raw GNN model outputs';
CREATE SCHEMA IF NOT EXISTS WS_DM_RISK.SILVER COMMENT = 'Conformed risk scores - private to Risk';
CREATE SCHEMA IF NOT EXISTS WS_DM_RISK.GOLD   COMMENT = 'Risk gold dynamic tables - candidates for data products';

USE ROLE WS_FINANCE_CONSUMER;
CREATE SCHEMA IF NOT EXISTS WS_DM_FINANCE.SILVER COMMENT = 'Finance working layer (filled in Lab 3)';
CREATE SCHEMA IF NOT EXISTS WS_DM_FINANCE.GOLD   COMMENT = 'Finance gold - Financial Exposure is built here in Lab 3';

USE ROLE WS_DATA_GOVERNOR;
CREATE SCHEMA IF NOT EXISTS WS_DM_GOVERNANCE.STANDARDS COMMENT = 'Enterprise tags and the data contract standard';
CREATE SCHEMA IF NOT EXISTS WS_DM_GOVERNANCE.QUALITY   COMMENT = 'Shared data metric function library (filled in Lab 1)';

USE ROLE ACCOUNTADMIN;
