-- =============================================================================
-- Listing definition: DP_FINANCIAL_EXPOSURE_V1  (generated from contracts/dp_financial_exposure_v1.yaml - do not edit by hand)
-- =============================================================================
-- Run as the owning role WS_FINANCE_CONSUMER. Platform rule 2: one share per listing.
-- Discovery: all internal accounts. Access: WS_FINANCE_CONSUMER, WS_DATA_GOVERNOR.
-- Others (for example WS_PROCUREMENT_PROVIDER, WS_RISK_PROVIDER) request access in Internal Marketplace.
-- Safe to re-run: an existing listing is updated.
-- =============================================================================
USE SECONDARY ROLES NONE;
USE ROLE WS_FINANCE_CONSUMER;
USE WAREHOUSE WS_DM_WH;

CREATE SHARE IF NOT EXISTS DP_FINANCIAL_EXPOSURE_V1_ORG_SHARE COMMENT = 'Share behind the organisational listing DP_FINANCIAL_EXPOSURE_V1';
GRANT USAGE ON DATABASE WS_DM_FINANCE TO SHARE DP_FINANCIAL_EXPOSURE_V1_ORG_SHARE;
GRANT USAGE ON SCHEMA WS_DM_FINANCE.GOLD TO SHARE DP_FINANCIAL_EXPOSURE_V1_ORG_SHARE;
GRANT SELECT ON VIEW WS_DM_FINANCE.GOLD.DP_FINANCIAL_EXPOSURE_V1 TO SHARE DP_FINANCIAL_EXPOSURE_V1_ORG_SHARE;

ALTER VIEW WS_DM_FINANCE.GOLD.DP_FINANCIAL_EXPOSURE_V1 SET TAG WS_DM_GOVERNANCE.STANDARDS.PRODUCT_STATUS = 'PUBLISHED';

CALL WS_DM_GOVERNANCE.STANDARDS.PUBLISH_ORG_LISTING('DP_FINANCIAL_EXPOSURE_V1', 'DP_FINANCIAL_EXPOSURE_V1_ORG_SHARE', $$
title: "Financial Exposure v1"
subtitle: "Finance - One row per supplier with open purchase orders"
description: "**Business purpose:** How much open purchase order value sits with each supplier, and how much of it is exposed to HIGH or CRITICAL risk suppliers, so Finance and Operations can plan for supply disruption.\n\n**Grain:** One row per supplier with open purchase orders. **Key:** VENDOR_ID.\n\n**Owner:** Finance (WS_FINANCE_CONSUMER). **Freshness:** Live: a secure view over the three source products, as fresh as they are.\n\n**Quality checks:** one_row_per_supplier, every_supplier_is_rated.\n\n**Restricted:** No individual order lines, only totals per supplier.\n\n**Usage rights:** Derived from SAP BDC data products (vendors, purchase orders). Internal use only unless SAP usage rights allow redistribution.\n\n**Contract:** contracts/dp_financial_exposure_v1.yaml"
organization_profile: "INTERNAL"
organization_targets:
  discovery:
    - all_internal_accounts: true
  access:
    - account: "{{ACCOUNT}}"
      roles:
        - "WS_FINANCE_CONSUMER"
        - "WS_DATA_GOVERNOR"
support_contact: "finance-data-steward@example.com"
approver_contact: "finance-data-steward@example.com"
request_approval_type: "REQUEST_AND_APPROVE_IN_SNOWFLAKE"
usage_examples:
  - title: "Example query"
    description: "Organisational listing DP_FINANCIAL_EXPOSURE_V1 (Internal Marketplace)"
    query: "SELECT ROUND(100 * SUM(IFF(IS_HIGH_RISK, OPEN_ORDER_VALUE, 0)) / SUM(OPEN_ORDER_VALUE), 2) AS EXPOSURE_PCT FROM ORGDATACLOUD$INTERNAL$DP_FINANCIAL_EXPOSURE_V1.GOLD.DP_FINANCIAL_EXPOSURE_V1"
data_dictionary:
  featured:
    database: "WS_DM_FINANCE"
    objects:
      - name: "DP_FINANCIAL_EXPOSURE_V1"
        schema: "GOLD"
        domain: "VIEW"
locations:
  access_regions:
    - name: "{{REGION}}"
$$);
