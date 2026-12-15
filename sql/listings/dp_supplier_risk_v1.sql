-- =============================================================================
-- Listing definition: DP_SUPPLIER_RISK_V1  (generated from contracts/dp_supplier_risk_v1.yaml - do not edit by hand)
-- =============================================================================
-- Run as the owning role WS_RISK_PROVIDER. Platform rule 2: one share per listing.
-- Discovery: all internal accounts. Access: WS_RISK_PROVIDER, WS_PROCUREMENT_PROVIDER.
-- Others (for example WS_FINANCE_CONSUMER) request access in Internal Marketplace.
-- Safe to re-run: an existing listing is updated.
-- =============================================================================
USE SECONDARY ROLES NONE;
USE ROLE WS_RISK_PROVIDER;
USE WAREHOUSE WS_DM_WH;

CREATE SHARE IF NOT EXISTS DP_SUPPLIER_RISK_V1_ORG_SHARE COMMENT = 'Share behind the organisational listing DP_SUPPLIER_RISK_V1';
GRANT USAGE ON DATABASE WS_DM_RISK TO SHARE DP_SUPPLIER_RISK_V1_ORG_SHARE;
GRANT USAGE ON SCHEMA WS_DM_RISK.GOLD TO SHARE DP_SUPPLIER_RISK_V1_ORG_SHARE;
GRANT SELECT ON VIEW WS_DM_RISK.GOLD.DP_SUPPLIER_RISK_V1 TO SHARE DP_SUPPLIER_RISK_V1_ORG_SHARE;

ALTER VIEW WS_DM_RISK.GOLD.DP_SUPPLIER_RISK_V1 SET TAG WS_DM_GOVERNANCE.STANDARDS.PRODUCT_STATUS = 'PUBLISHED';

CALL WS_DM_GOVERNANCE.STANDARDS.PUBLISH_ORG_LISTING('DP_SUPPLIER_RISK_V1', 'DP_SUPPLIER_RISK_V1_ORG_SHARE', $$
title: "Supplier Risk v1"
subtitle: "Risk - One row per supplier"
description: "**Business purpose:** A risk score and category for every supplier, predicted by the graph neural network from supplier links, trade flows and regional risk, so teams can prioritise supplier risk consistently.\n\n**Grain:** One row per supplier. **Key:** VENDOR_ID.\n\n**Owner:** Risk (WS_RISK_PROVIDER). **Freshness:** 1 day.\n\n**Quality checks:** one_score_per_supplier, every_supplier_is_rated.\n\n**Restricted:** Model embeddings and contributing factors stay in the Risk bronze layer.\n\n**Usage rights:** Not SAP data. Model output owned by Risk Intelligence.\n\n**Contract:** contracts/dp_supplier_risk_v1.yaml"
organization_profile: "INTERNAL"
organization_targets:
  discovery:
    - all_internal_accounts: true
  access:
    - account: "{{ACCOUNT}}"
      roles:
        - "WS_RISK_PROVIDER"
        - "WS_PROCUREMENT_PROVIDER"
support_contact: "risk-data-steward@example.com"
approver_contact: "risk-data-steward@example.com"
request_approval_type: "REQUEST_AND_APPROVE_IN_SNOWFLAKE"
usage_examples:
  - title: "Example query"
    description: "Organisational listing DP_SUPPLIER_RISK_V1 (Internal Marketplace)"
    query: "SELECT RISK_CATEGORY, COUNT(*) AS SUPPLIERS FROM ORGDATACLOUD$INTERNAL$DP_SUPPLIER_RISK_V1.GOLD.DP_SUPPLIER_RISK_V1 GROUP BY RISK_CATEGORY"
data_dictionary:
  featured:
    database: "WS_DM_RISK"
    objects:
      - name: "DP_SUPPLIER_RISK_V1"
        schema: "GOLD"
        domain: "VIEW"
locations:
  access_regions:
    - name: "{{REGION}}"
$$);
