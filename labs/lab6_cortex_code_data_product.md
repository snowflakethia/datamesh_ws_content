# Lab 6: Self-Service Data Platform with Cortex Code

**Time:** 15 minutes. **Account:** main. **Role:** `WS_RISK_PROVIDER`. This lab is last so it can be dropped if the session runs late.

**After this lab you can say:**
- "Self-service means a domain team can build a compliant product without waiting for central IT."
- "Cortex Code drafts the product, contract and checks from a prompt, but the owner still reviews it against the standard."

---

> ### Architecture decision: what does "self-service" mean for a data mesh platform?
>
> | The platform team provides | The domain team does on its own |
> | --- | --- |
> | Standard templates (contract), standard checks (quality library), standard tools (`CHECK_PRODUCT`, `PUBLISH_ORG_LISTING`, `SET_ORG_LISTING_ACCESS`) | Builds its products with them |
> | An AI assistant (Cortex Code) that knows the account and the standard | Describes what it needs in business terms; reviews what is generated |
> | Automated compliance (`CHECK_ALL_PRODUCTS`) | Fixes its own findings |
>
> **Today:** Risk Intelligence needs a new product, **Material Risk v1**, for Engineering. Nobody from central IT is involved.

---

## Part A: Prompt (8 minutes)

1. Switch your role to **WS_RISK_PROVIDER**.
2. Open Cortex Code: select **CoCo** at the top of the left navigation (or the CoCo button at the bottom right of any page).
3. Open `labs/lab6_prompt.md` in another tab, copy the prompt, paste it into Cortex Code and send it.
4. Cortex Code shows the SQL it plans to run. Read it, then let it run. It should create the silver view, the gold dynamic table, two quality checks, the secure view with comments, the tags and the steward contact, draft a YAML contract, and run `CHECK_PRODUCT`.

## Part B: Review (5 minutes)

Work through `labs/lab6_checklist.md`. Lines 1 to 6, 8 to 10 and 15 are verified by:

```sql
USE SECONDARY ROLES NONE;
USE ROLE WS_RISK_PROVIDER;
USE WAREHOUSE WS_DM_WH;
CALL WS_DM_GOVERNANCE.STANDARDS.CHECK_PRODUCT('WS_DM_RISK.GOLD.DP_MATERIAL_RISK_V1');
SELECT COUNT(*) AS MATERIALS, COUNT(DISTINCT MATERIAL_ID) AS KEYS, COUNT_IF(RISK_CATEGORY IS NULL) AS UNRATED
FROM WS_DM_RISK.GOLD.DP_MATERIAL_RISK_V1;
```

**Checkpoint 6:** `COMPLIANT`, and 26 materials, 26 keys, 0 unrated.

The remaining lines (purpose, semantics, the right columns, usage rights) need you. Read the YAML contract that Cortex Code drafted: does it describe the product in words Engineering would understand? If not, ask Cortex Code to improve that section.

If Cortex Code got stuck or produced something different, run `labs/lab6_solution.sql`: it is the reference answer, and the checkpoint is the same.

## Part C: Compare (2 minutes)

Run the governor's sweep again:

```sql
USE ROLE WS_DATA_GOVERNOR;
CALL WS_DM_GOVERNANCE.STANDARDS.CHECK_ALL_PRODUCTS();
```

Five products are now listed. The new one meets the same standard as the four you built by hand, and the governance team learned about it from the sweep, not from a ticket.

**Progress check:** row `L6` of `sql/validation/lab_progress_check.sql` shows **PASS**.

---

> ### SAP example: from ABAP ticket to self-service
>
> In many SAP landscapes a new report on materials and BOMs means a request to the BW or ABAP team: a new extractor, a new InfoProvider, a transport, weeks of lead time. Here the Risk domain describes the product in business terms, an assistant drafts it against the enterprise standard, and the domain owner reviews and owns it.
>
> The SAP team's expertise is still needed, in a different place: making sure the SAP BDC data products (materials, BOM) are correct and well documented at the source, so every domain that builds on them inherits that quality.
