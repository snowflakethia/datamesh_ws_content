-- =============================================================================
-- Listing definition: DP_OPEN_PURCHASE_ORDERS_V1  (generated from contracts/dp_open_purchase_orders_v1.yaml - do not edit by hand)
-- =============================================================================
-- Run as the owning role WS_PROCUREMENT_PROVIDER. Platform rule 2: one share per listing.
-- Discovery: all internal accounts. Access: WS_PROCUREMENT_PROVIDER.
-- Others (for example WS_FINANCE_CONSUMER) request access in Internal Marketplace.
-- Safe to re-run: an existing listing is updated.
-- =============================================================================
USE SECONDARY ROLES NONE;
USE ROLE WS_PROCUREMENT_PROVIDER;
USE WAREHOUSE WS_DM_WH;

CREATE SHARE IF NOT EXISTS DP_OPEN_PURCHASE_ORDERS_V1_ORG_SHARE COMMENT = 'Share behind the organisational listing DP_OPEN_PURCHASE_ORDERS_V1';
GRANT USAGE ON DATABASE WS_DM_PROCUREMENT TO SHARE DP_OPEN_PURCHASE_ORDERS_V1_ORG_SHARE;
GRANT USAGE ON SCHEMA WS_DM_PROCUREMENT.GOLD TO SHARE DP_OPEN_PURCHASE_ORDERS_V1_ORG_SHARE;
GRANT SELECT ON VIEW WS_DM_PROCUREMENT.GOLD.DP_OPEN_PURCHASE_ORDERS_V1 TO SHARE DP_OPEN_PURCHASE_ORDERS_V1_ORG_SHARE;

ALTER VIEW WS_DM_PROCUREMENT.GOLD.DP_OPEN_PURCHASE_ORDERS_V1 SET TAG WS_DM_GOVERNANCE.STANDARDS.PRODUCT_STATUS = 'PUBLISHED';

CALL WS_DM_GOVERNANCE.STANDARDS.PUBLISH_ORG_LISTING('DP_OPEN_PURCHASE_ORDERS_V1', 'DP_OPEN_PURCHASE_ORDERS_V1_ORG_SHARE', $$
title: "Open Purchase Orders v1"
subtitle: "Procurement - One row per open SAP purchase order"
description: "**Business purpose:** Shows every purchase order that is still open, with its value and promised delivery date, so other teams can measure committed spend and supply exposure without reading SAP tables.\n\n**Grain:** One row per open SAP purchase order. **Key:** PO_ID.\n\n**Owner:** Procurement (WS_PROCUREMENT_PROVIDER). **Freshness:** 1 day.\n\n**Quality checks:** every_order_has_a_supplier, po_id_is_unique, lead_time_within_policy.\n\n**Restricted:** None beyond SAP usage rights. Prices are commercially sensitive; share externally only with approval.\n\n**Usage rights:** Sourced from the SAP BDC purchase order data product. Check the SAP agreement and BDC Connect usage rights before sharing outside the organisation.\n\n**Contract:** contracts/dp_open_purchase_orders_v1.yaml"
organization_profile: "INTERNAL"
organization_targets:
  discovery:
    - all_internal_accounts: true
  access:
    - account: "{{ACCOUNT}}"
      roles:
        - "WS_PROCUREMENT_PROVIDER"
support_contact: "procurement-data-steward@example.com"
approver_contact: "procurement-data-steward@example.com"
request_approval_type: "REQUEST_AND_APPROVE_IN_SNOWFLAKE"
usage_examples:
  - title: "Example query"
    description: "Organisational listing DP_OPEN_PURCHASE_ORDERS_V1 (Internal Marketplace)"
    query: "SELECT VENDOR_ID, COUNT(*) AS OPEN_ORDERS, SUM(ORDER_VALUE) AS OPEN_VALUE FROM ORGDATACLOUD$INTERNAL$DP_OPEN_PURCHASE_ORDERS_V1.GOLD.DP_OPEN_PURCHASE_ORDERS_V1 GROUP BY VENDOR_ID ORDER BY OPEN_VALUE DESC"
data_dictionary:
  featured:
    database: "WS_DM_PROCUREMENT"
    objects:
      - name: "DP_OPEN_PURCHASE_ORDERS_V1"
        schema: "GOLD"
        domain: "VIEW"
locations:
  access_regions:
    - name: "{{REGION}}"
$$);
