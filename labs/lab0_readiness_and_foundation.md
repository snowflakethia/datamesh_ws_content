# Lab 0: Readiness check and tour of the domain foundation

**Time:** 25 minutes (10 minutes hands-on, 15 minutes instructor tour). **Account:** main. **Role:** you switch roles during the lab.

**After this lab you can say:**
- "My environment is ready, and I know which objects the setup built for me and why."
- "A domain on Snowflake is a database or schema plus an owning role. Ownership is a privilege, not an org chart."

---

## Part A: Run the readiness check (3 minutes)

1. In the `datamesh_ws_content` Git workspace, open `sql/validation/readiness_check.sql`.
2. Role **ACCOUNTADMIN**. Select **Run All**.

**Checkpoint A:** every row is **PASS**, ending with `R00 OVERALL 11/11 PASS`. If a row fails, run `snowsight/01_setup.sql` again and raise your hand.

Look at rows R08 and R09. They hold the number this session is about: **13.33%** of open purchase order value sits with HIGH or CRITICAL risk suppliers. The check computed it as ACCOUNTADMIN. By the end of Lab 3, Finance will reproduce it **without** being given Procurement's SAP data.

---

## Part B: See the domains from each role (7 minutes)

Create a new SQL file in your workspace (**+ Add new**, then **SQL File**) and run each block in turn.

### B1. Turn off secondary roles first

```sql
USE SECONDARY ROLES NONE;
USE WAREHOUSE WS_DM_WH;
```

> **Why:** by default Snowflake also applies all the other roles granted to you, including ACCOUNTADMIN. That would hide every access boundary in this lab. With secondary roles off, you see exactly what the current role can see.

### B2. Procurement: owns its SAP data, silver and gold

```sql
USE ROLE WS_PROCUREMENT_PROVIDER;
SHOW DATABASES;
SELECT COUNT(*) AS open_orders, SUM(ORDER_VALUE) AS open_value
FROM WS_DM_PROCUREMENT.GOLD.OPEN_PURCHASE_ORDERS;
```

**Expected:** besides the default databases every account has (`SNOWFLAKE`, `SNOWFLAKE_SAMPLE_DATA`, `SNOWFLAKE_LEARNING_DB` and your personal `USER$<name>`), Procurement sees `WS_DM_PROCUREMENT`, the two SAP snapshot databases it uses (vendors and purchase orders) and `WS_DM_GOVERNANCE`. It does not see the materials or bill-of-materials snapshots, Risk or Finance. There are 35 open orders, worth 37,057,350.34.

### B3. Risk: owns the GNN model outputs, and cannot see Procurement

```sql
USE ROLE WS_RISK_PROVIDER;
SELECT RISK_CATEGORY, COUNT(*) AS suppliers
FROM WS_DM_RISK.GOLD.SUPPLIER_RISK
GROUP BY 1 ORDER BY 1;

SELECT COUNT(*) FROM WS_DM_PROCUREMENT.GOLD.OPEN_PURCHASE_ORDERS;   -- expect an error
```

**Expected:** CRITICAL 2, HIGH 4, MEDIUM 44. The second query fails with `Database 'WS_DM_PROCUREMENT' does not exist or not authorized.`

### B4. Finance: has nothing yet

```sql
USE ROLE WS_FINANCE_CONSUMER;
SHOW DATABASES;
SELECT COUNT(*) FROM WS_DM_PROCUREMENT.GOLD.OPEN_PURCHASE_ORDERS;   -- expect an error
SELECT COUNT(*) FROM S4_ZPURCHASEORDERS_DP_DELTA_SHARING_V1."s4_zpurchaseorders_dp_srv:v1"."s4custom_purchase_orders";  -- expect an error
```

**Expected:** besides the default databases, Finance sees only its own empty `WS_DM_FINANCE`, plus `WS_DM_GOVERNANCE` and `WS_DM_ADMIN` (used by the readiness check). Both queries fail with `... does not exist or not authorized.`

### B5. Who owns what

```sql
USE ROLE ACCOUNTADMIN;
SHOW DATABASES LIKE 'WS_DM_%';
```

Look at the `owner` column:

| Database | Owner | Meaning |
| --- | --- | --- |
| `WS_DM_PROCUREMENT` | `WS_PROCUREMENT_PROVIDER` | Procurement decides who can use its data |
| `WS_DM_RISK` | `WS_RISK_PROVIDER` | Risk decides who can use its data |
| `WS_DM_FINANCE` | `WS_FINANCE_CONSUMER` | Finance's own space |
| `WS_DM_GOVERNANCE` | `WS_DATA_GOVERNOR` | Enterprise standards: tags now, the contract template and quality checks from Lab 1 |

**Checkpoint B:** you have seen one successful query per domain, and three denied queries (B3, and the two in B4).

Switch back before you continue:

```sql
USE ROLE ACCOUNTADMIN;
USE SECONDARY ROLES ALL;
```

---

## Part C: Instructor tour (15 minutes)

Follow along in Snowsight under **Catalog**, then **Database Explorer**. The instructor walks through:

1. **Bronze:** the four `S4_Z*_DP_DELTA_SHARING_V1` databases. In production these are SAP BDC data products, mounted through BDC Connect as catalog-linked databases. They are used in place and never copied.
2. **Silver:** `WS_DM_PROCUREMENT.SILVER.VENDORS` includes supplier phone numbers. Silver is private to the domain and never shared.
3. **Gold:** the three dynamic tables, their target lag and refresh history, and the `PRODUCT_STATUS = CANDIDATE` tag.
4. **The open question:** is `WS_DM_PROCUREMENT.GOLD.OPEN_PURCHASE_ORDERS` a data product? Who owns it, what does a row mean, how fresh is it, what quality is promised, and how does Finance find it? Lab 1 answers these questions.

---

## What you have now

| Domain | Role | Bronze | Silver (private) | Gold (product candidates) |
| --- | --- | --- | --- | --- |
| Procurement | `WS_PROCUREMENT_PROVIDER` | SAP vendors, SAP purchase orders | `VENDORS`, `PURCHASE_ORDERS` | `SUPPLIER_MASTER`, `OPEN_PURCHASE_ORDERS` |
| Risk Intelligence | `WS_RISK_PROVIDER` | GNN risk scores, links, bottlenecks | `SUPPLIER_RISK_SCORES` | `SUPPLIER_RISK` |
| Finance | `WS_FINANCE_CONSUMER` | none | none yet | none yet (`FINANCIAL_EXPOSURE` in Lab 3) |
| Data Governance | `WS_DATA_GOVERNOR` | none | none | Standards: `DATA_DOMAIN`, `DATA_OWNER`, `PRODUCT_STATUS` tags |
