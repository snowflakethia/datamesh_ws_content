# Pre-work guide: Data Mesh and Data Products on Snowflake (Part 1)

This guide has two parts:

- **Part A: participant pre-work** (Steps 1 to 6). Every participant, about 30 minutes (allow up to 60).
- **Part B: instructor pre-setup for the 90-minute session** (Steps 7 to 12). The instructor, in every main account, after Part A. About 30 minutes per account. Skip it for the full-day (210-minute) workshop.

**You need:** a web browser and the two Snowflake accounts your instructor sent you. Nothing to install.

Do Part A before the session. At the end, a readiness check confirms your environment is ready.

## Part A: participant pre-work

| Step | What you do | Account | Time |
| --- | --- | --- | --- |
| 1 | Sign in to both accounts and note their identifiers | Main and partner | 5 min |
| 2 | Connect the main account to the workshop repository | Main | 5 min |
| 3 | Create the Git workspace | Main | 3 min |
| 4 | Run the setup | Main | 5 min |
| 5 | Set up the partner account | Partner | 5 min |
| 6 | Confirm the readiness check | Main | 2 min |

All data in this workshop is synthetic.

---

## Step 1: Sign in to both accounts

You have two Snowflake accounts, each in its own organisation:

| Account | Plays the part of | Used in |
| --- | --- | --- |
| **Main** | Your company: Procurement, Risk, Finance and Data Governance domains | All labs |
| **Partner** | An external logistics partner | Optional External Sharing lab only |

Both are Enterprise edition, in the same AWS region, with AI features enabled.

1. Open the main account URL and sign in.
2. Check your role, shown at the bottom left under your name. It must be **ACCOUNTADMIN**. If it isn't, select your name, then **Switch role**, then **ACCOUNTADMIN**.
3. Note the account identifier: select your name, then **Account**, then **View account details**. Write down **Account identifier**, in the form `ORGNAME.ACCOUNTNAME`.
4. In a second browser tab (or a private window), sign in to the partner account and note its identifier the same way.

**Checkpoint 1:** you have two identifiers, for example `HJOHQNN.KN41589` (main) and `LCOAEVD.YL64429` (partner).

---

## Step 2: Connect the main account to the workshop repository

This is the only file you copy by hand in the main account.

1. Open this URL in your browser:
   `https://raw.githubusercontent.com/snowflakethia/datamesh_ws_content/main/snowsight/00_bootstrap.sql`
2. Select all (Ctrl/Cmd + A) and copy (Ctrl/Cmd + C).
3. In the **main** account in Snowsight, select **Workspaces** in the left navigation, then **My Workspace**, then **+ Add new**, then **SQL File**. Paste the script.
4. Check that the role in the editor's context bar is **ACCOUNTADMIN**. You don't need a warehouse.
5. Select **Run All** (Ctrl/Cmd + Shift + Enter).

**Checkpoint 2:** the last result lists exactly 4 files: `s4custom_billofmaterials.csv`, `s4custom_materials.csv`, `s4custom_purchase_orders.csv` and `s4custom_vendors.csv`.

---

## Step 3: Create the Git workspace

The Git workspace shows every workshop file in Snowsight, so you can open and run them without copying.

1. In the left navigation, select **Workspaces**.
2. Select the small **+** next to the workspace name. Under *Create new*, select **Git workspace**.
3. Fill in the dialog:

   | Field | Value |
   | --- | --- |
   | Repository URL | `https://github.com/snowflakethia/datamesh_ws_content.git` |
   | Workspace name | `datamesh_ws_content` |
   | API integration | `WS_DM_GIT_API_INTEGRATION` |
   | Authentication | **Public repository** |

4. Select **Create**.

**Checkpoint 3:** the file list shows the folders `contracts/`, `data/`, `docs/`, `labs/`, `snowsight/` and `sql/`.

---

## Step 4: Run the setup (main account)

1. In the `datamesh_ws_content` workspace, open `snowsight/01_setup.sql`.
2. Set the role to **ACCOUNTADMIN**. Leave the warehouse empty; the script chooses its own.
3. Select **Run All**. It takes about 2 to 3 minutes.

The setup builds the domain foundation you will use in every lab:

| Layer | What is created |
| --- | --- |
| Bronze | 4 SAP BDC snapshot databases (vendors, materials, purchase orders, bills of materials), plus external trade, regional risk, contract and GNN model data. 867 rows in total |
| Domains | One database and one owning role for each domain: `WS_DM_PROCUREMENT`, `WS_DM_RISK`, `WS_DM_FINANCE`, `WS_DM_GOVERNANCE` |
| Silver | Conformed views, private to each domain |
| Gold | 3 dynamic tables: `SUPPLIER_MASTER`, `OPEN_PURCHASE_ORDERS`, `SUPPLIER_RISK` |

**Checkpoint 4:** the last result is the readiness table. Every row is **PASS**, ending with `R00 OVERALL 11/11 PASS`.

---

## Step 5: Set up the partner account

1. Open this URL in your browser:
   `https://raw.githubusercontent.com/snowflakethia/datamesh_ws_content/main/snowsight/02_setup_partner.sql`
   and copy everything.
2. Switch to the **partner** account. Select **Workspaces**, then **My Workspace**, then **+ Add new**, then **SQL File**. Paste the script.
3. Set the role to **ACCOUNTADMIN** and select **Run All**.

**Checkpoint 5:** 4 rows, all **PASS**. Row `P03` shows the same region as your main account. Row `P04` shows the partner account identifier you wrote down in Step 1.

---

## Step 6: Confirm you are ready

In the main account, open `sql/validation/readiness_check.sql` in the Git workspace and select **Run All**. You will run this again at the start of the session (Lab 0).

| Check | What it proves |
| --- | --- |
| R01, R02 | The five workshop roles and the warehouse exist |
| R03, R04 | All 867 rows are loaded |
| R05 to R07 | The three gold dynamic tables exist, have refreshed and hold the right rows |
| R08, R09 | The business checkpoint: **13.33%** of open purchase order value (4,939,484.84) sits with HIGH or CRITICAL risk suppliers |
| R10 | Finance cannot read any Procurement data yet, not even gold |
| R11 | The legacy central report is in place (you will need it at the end of the session) |

Bring your two account identifiers to the session.

---

## Part B: instructor pre-setup for the 90-minute session

The 90-minute session is demo-led with one hands-on lab (Lab 3, Internal Marketplace). Labs 1 and 2 are pre-built so the demos can show them and Lab 3 can start at once. A Streamlit dashboard, the **CFO view**, opens and closes the session: it shows the central report's **12.98%** and, once participants finish Lab 3, Finance's **13.33%**.

| Step | What you do | Account | Time |
| --- | --- | --- | --- |
| 7 | Pre-build Labs 1 and 2 | Main | 8 min |
| 8 | Deploy the CFO dashboard | Main | 3 min |
| 9 | Rehearse Lab 3 and the revoke | Main | 8 min |
| 10 | Rehearse Cortex Code | Main | 8 min |
| 11 | Capture the screenshots | Main | 5 min |
| 12 | Reset to the start of the session | Main | 2 min |

### Step 7: Pre-build Labs 1 and 2

1. In the `datamesh_ws_content` workspace, open `labs/lab1_solution.sql`, set the role to **ACCOUNTADMIN** and select **Run All**.
2. Wait 5 minutes for the first quality results (the data metric schedule), then open `labs/lab2_solution.sql` and select **Run All**.
3. Run `sql/validation/lab_progress_check.sql`.

**Checkpoint 7:** rows `L1` and `L2` are **PASS**, row `L3a` is not yet passing. In **Catalog > Internal Marketplace** you see three products.

### Step 8: Deploy the CFO dashboard

1. Open `sql/setup/90_cfo_dashboard.sql` and select **Run All** as **ACCOUNTADMIN**. It fetches the repository, creates a one-row summary of the legacy report that Finance may read, and creates the Streamlit app `WS_DM_FINANCE.APPS.CFO_EXPOSURE_DASHBOARD`, owned by **WS_FINANCE_CONSUMER**.
2. In the navigation menu, select **Workspaces > Streamlit**, then **Supplier Risk Exposure - CFO view**.

**Checkpoint 8:** the last result shows `EXPOSURE_PCT 12.98` and `ORDERS_COUNTED 120`. The app shows tile A at **12.98%** and tile B as **Not yet available**.

The app runs with Finance's privileges, so it can only show what Finance may see. Finance can read only the one-row summary, never the SAP rows: readiness row `R10` still passes.

### Step 9: Rehearse Lab 3 and the revoke

1. Run `labs/lab3_solution.sql`. Tile B of the dashboard changes to **13.33%** within 10 seconds (it refreshes itself).
2. Run Part D of `labs/lab5_federated_governance.md` (revoke). Tile B changes to **Access revoked by the data owner**. Run the restore; tile B returns to 13.33%.

### Step 10: Rehearse Cortex Code

In Cortex Code, run the prompt in `labs/lab6_prompt.md` and check it ends with `CHECK_PRODUCT` **COMPLIANT**. If it does not, use `labs/lab6_solution.sql` in the session instead. Keep the result: Demo 4 shows it.

### Step 11: Capture the screenshots

The 90-minute deck (`instructor/slides/Part1_90min_Client.pptx`) has a placeholder for every screenshot still to capture, each named with its file in `instructor/slides/assets/`. While the account is in the state from Steps 9 and 10, capture:

| File | What to capture |
| --- | --- |
| `ui_cfo_dashboard_after.png` | CFO view, tile B at 13.33% |
| `ui_cfo_dashboard_revoked.png` | CFO view during the revoke |
| `ui_check_product.png` | Result grid of `CHECK_PRODUCT` on `DP_OPEN_PURCHASE_ORDERS_V1` |
| `ui_internal_sharing_requests.png` | **Data sharing > Internal sharing > Requests** with Finance's requests |
| `ui_locator_query.png` | Lab 3 checkpoint query returning 13.33% |
| `ui_check_all_products.png` | Result of `CHECK_ALL_PRODUCTS` (Lab 5) |

`ui_cfo_dashboard_before.png` is already in the deck.

### Step 12: Reset to the start of the session

Run `sql/setup/91_reset_before_session.sql` as **ACCOUNTADMIN**. It removes Finance's product, its listing and its access to the three listings. Labs 1 and 2 stay built.

**Checkpoint 12:** `FINANCE_PRODUCT 0`, `FINANCE_LISTING 0`, and the probe returns `bronze=DENIED;silver=DENIED;gold=DENIED`. The CFO view shows 12.98% and **Not yet available** again.

> Do not run Lab 3 again after Step 12: participants run it live in the session.

---

## If something goes wrong

| Problem | Fix |
| --- | --- |
| The **API integration** list in Step 3 is empty | Cancel. Run Step 2 first. Then switch your user role (bottom left, your name, then **Switch role**) to **ACCOUNTADMIN** and open the dialog again |
| `Repository not found` | Check the URL: `https://github.com/snowflakethia/datamesh_ws_content.git` |
| No **Git workspace** option | Ask your instructor for the copy-and-paste version of the setup |
| A readiness row shows **FAIL** | Run `snowsight/01_setup.sql` again. It is safe to re-run and repairs a partial setup. If the row still fails, send the readiness table to your instructor |
| `R03` shows more rows than expected | The SAP snapshot databases already existed in your account (for example from another workshop) and contain changed data. Tell your instructor |
| Step 8: `File ... streamlit/cfo_dashboard ... not found` | The account's copy of the repository is older than the app. Run `ALTER GIT REPOSITORY WS_DM_ADMIN.GIT.DATAMESH_WS_CONTENT FETCH;` and run the script again |
| CFO view tile B stays **Not yet available** after Lab 3 | Select **Refresh**. If it persists, check that `WS_DM_FINANCE.GOLD.DP_FINANCIAL_EXPOSURE_V1` exists and that Lab 3 Part A access has arrived (about a minute) |
| Wrong role | Every script needs **ACCOUNTADMIN**. Check the role in the editor's context bar before you select Run All |

To remove the workshop afterwards: in the main account, run `snowsight/99_remove_setup.sql` from the Git workspace. It also removes the CFO dashboard. In the partner account, copy, paste and run `sql/teardown/98_teardown_partner.sql`.
