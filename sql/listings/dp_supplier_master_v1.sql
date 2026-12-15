-- =============================================================================
-- Listing definition: DP_SUPPLIER_MASTER_V1  (generated from contracts/dp_supplier_master_v1.yaml - do not edit by hand)
-- =============================================================================
-- Run as the owning role WS_PROCUREMENT_PROVIDER. Platform rule 2: one share per listing.
-- Discovery: all internal accounts. Access: WS_PROCUREMENT_PROVIDER, WS_RISK_PROVIDER.
-- Others (for example WS_FINANCE_CONSUMER) request access in Internal Marketplace.
-- Safe to re-run: an existing listing is updated.
-- =============================================================================
USE SECONDARY ROLES NONE;
USE ROLE WS_PROCUREMENT_PROVIDER;
USE WAREHOUSE WS_DM_WH;

CREATE SHARE IF NOT EXISTS DP_SUPPLIER_MASTER_V1_ORG_SHARE COMMENT = 'Share behind the organisational listing DP_SUPPLIER_MASTER_V1';
GRANT USAGE ON DATABASE WS_DM_PROCUREMENT TO SHARE DP_SUPPLIER_MASTER_V1_ORG_SHARE;
GRANT USAGE ON SCHEMA WS_DM_PROCUREMENT.GOLD TO SHARE DP_SUPPLIER_MASTER_V1_ORG_SHARE;
GRANT SELECT ON VIEW WS_DM_PROCUREMENT.GOLD.DP_SUPPLIER_MASTER_V1 TO SHARE DP_SUPPLIER_MASTER_V1_ORG_SHARE;

ALTER VIEW WS_DM_PROCUREMENT.GOLD.DP_SUPPLIER_MASTER_V1 SET TAG WS_DM_GOVERNANCE.STANDARDS.PRODUCT_STATUS = 'PUBLISHED';

CALL WS_DM_GOVERNANCE.STANDARDS.PUBLISH_ORG_LISTING('DP_SUPPLIER_MASTER_V1', 'DP_SUPPLIER_MASTER_V1_ORG_SHARE', $$
title: "Supplier Master v1"
subtitle: "Procurement - One row per supplier"
description: "**Business purpose:** The trusted list of suppliers with country, tier and financial health, so every team uses the same supplier names and identifiers.\n\n**Grain:** One row per supplier. **Key:** VENDOR_ID.\n\n**Owner:** Procurement (WS_PROCUREMENT_PROVIDER). **Freshness:** 1 day.\n\n**Quality checks:** vendor_id_is_unique, every_supplier_has_a_country.\n\n**Restricted:** Supplier telephone numbers are withheld (they stay in the Procurement silver layer).\n\n**Usage rights:** Sourced from the SAP BDC vendor data product. Check the SAP agreement and BDC Connect usage rights before sharing outside the organisation.\n\n**Contract:** contracts/dp_supplier_master_v1.yaml"
organization_profile: "INTERNAL"
organization_targets:
  discovery:
    - all_internal_accounts: true
  access:
    - account: "{{ACCOUNT}}"
      roles:
        - "WS_PROCUREMENT_PROVIDER"
        - "WS_RISK_PROVIDER"
support_contact: "procurement-data-steward@example.com"
approver_contact: "procurement-data-steward@example.com"
request_approval_type: "REQUEST_AND_APPROVE_IN_SNOWFLAKE"
usage_examples:
  - title: "Example query"
    description: "Organisational listing DP_SUPPLIER_MASTER_V1 (Internal Marketplace)"
    query: "SELECT COUNTRY_CODE, COUNT(*) AS SUPPLIERS FROM ORGDATACLOUD$INTERNAL$DP_SUPPLIER_MASTER_V1.GOLD.DP_SUPPLIER_MASTER_V1 GROUP BY COUNTRY_CODE ORDER BY SUPPLIERS DESC"
data_dictionary:
  featured:
    database: "WS_DM_PROCUREMENT"
    objects:
      - name: "DP_SUPPLIER_MASTER_V1"
        schema: "GOLD"
        domain: "VIEW"
locations:
  access_regions:
    - name: "{{REGION}}"
$$);
