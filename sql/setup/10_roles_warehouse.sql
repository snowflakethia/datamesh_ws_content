-- =============================================================================
-- Setup 10 - Domain roles and the shared warehouse
-- =============================================================================
-- One role per domain. A domain on Snowflake is a database plus an owning role:
-- ownership is a privilege, not an org chart.
--   WS_PROCUREMENT_PROVIDER  owns Supplier Master and Open Purchase Orders
--   WS_RISK_PROVIDER         owns Supplier Risk
--   WS_FINANCE_CONSUMER      consumes products, later publishes Financial Exposure
--   WS_DATA_GOVERNOR         owns the standards: tags, contract template, quality checks
--   WS_DM_ADMIN_ROLE         platform team: owns the workshop admin database
-- All roles roll up to SYSADMIN, and are granted to the user running setup so
-- the labs can switch between them.
-- Safe to re-run.
-- =============================================================================
USE ROLE ACCOUNTADMIN;

CREATE ROLE IF NOT EXISTS WS_PROCUREMENT_PROVIDER COMMENT = 'Data mesh workshop - Procurement domain (provider)';
CREATE ROLE IF NOT EXISTS WS_RISK_PROVIDER        COMMENT = 'Data mesh workshop - Risk Intelligence domain (provider)';
CREATE ROLE IF NOT EXISTS WS_FINANCE_CONSUMER     COMMENT = 'Data mesh workshop - Finance domain (consumer, later producer)';
CREATE ROLE IF NOT EXISTS WS_DATA_GOVERNOR        COMMENT = 'Data mesh workshop - Data Governance (standards and checks)';
CREATE ROLE IF NOT EXISTS WS_DM_ADMIN_ROLE        COMMENT = 'Data mesh workshop - platform team (admin database)';

GRANT ROLE WS_PROCUREMENT_PROVIDER TO ROLE SYSADMIN;
GRANT ROLE WS_RISK_PROVIDER        TO ROLE SYSADMIN;
GRANT ROLE WS_FINANCE_CONSUMER     TO ROLE SYSADMIN;
GRANT ROLE WS_DATA_GOVERNOR        TO ROLE SYSADMIN;
GRANT ROLE WS_DM_ADMIN_ROLE        TO ROLE SYSADMIN;

-- Grant every workshop role to the user running setup.
EXECUTE IMMEDIATE $$
DECLARE
  u VARCHAR DEFAULT CURRENT_USER();
BEGIN
  EXECUTE IMMEDIATE 'GRANT ROLE WS_PROCUREMENT_PROVIDER TO USER "' || u || '"';
  EXECUTE IMMEDIATE 'GRANT ROLE WS_RISK_PROVIDER TO USER "' || u || '"';
  EXECUTE IMMEDIATE 'GRANT ROLE WS_FINANCE_CONSUMER TO USER "' || u || '"';
  EXECUTE IMMEDIATE 'GRANT ROLE WS_DATA_GOVERNOR TO USER "' || u || '"';
  EXECUTE IMMEDIATE 'GRANT ROLE WS_DM_ADMIN_ROLE TO USER "' || u || '"';
  RETURN 'Workshop roles granted to ' || u;
END;
$$;

-- One XSMALL warehouse for the whole workshop keeps trial credit use low.
-- In production each domain would usually run its own warehouse.
CREATE WAREHOUSE IF NOT EXISTS WS_DM_WH
  WAREHOUSE_SIZE = XSMALL
  AUTO_SUSPEND = 60
  AUTO_RESUME = TRUE
  INITIALLY_SUSPENDED = TRUE
  COMMENT = 'Data mesh workshop - shared XSMALL warehouse';

GRANT USAGE ON WAREHOUSE WS_DM_WH TO ROLE WS_PROCUREMENT_PROVIDER;
GRANT USAGE ON WAREHOUSE WS_DM_WH TO ROLE WS_RISK_PROVIDER;
GRANT USAGE ON WAREHOUSE WS_DM_WH TO ROLE WS_FINANCE_CONSUMER;
GRANT USAGE ON WAREHOUSE WS_DM_WH TO ROLE WS_DATA_GOVERNOR;
GRANT USAGE ON WAREHOUSE WS_DM_WH TO ROLE WS_DM_ADMIN_ROLE;
