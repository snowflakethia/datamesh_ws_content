# Pre-work guide: Data Mesh and Data Products on Snowflake (Part 1)

**Time:** about 30 minutes (allow up to 60). **You need:** a web browser and the two Snowflake accounts your instructor sent you. Nothing to install.

Do this before the session. At the end, a readiness check confirms your environment is ready.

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

## If something goes wrong

| Problem | Fix |
| --- | --- |
| The **API integration** list in Step 3 is empty | Cancel. Run Step 2 first. Then switch your user role (bottom left, your name, then **Switch role**) to **ACCOUNTADMIN** and open the dialog again |
| `Repository not found` | Check the URL: `https://github.com/snowflakethia/datamesh_ws_content.git` |
| No **Git workspace** option | Ask your instructor for the copy-and-paste version of the setup |
| A readiness row shows **FAIL** | Run `snowsight/01_setup.sql` again. It is safe to re-run and repairs a partial setup. If the row still fails, send the readiness table to your instructor |
| `R03` shows more rows than expected | The SAP snapshot databases already existed in your account (for example from another workshop) and contain changed data. Tell your instructor |
| Wrong role | Every script needs **ACCOUNTADMIN**. Check the role in the editor's context bar before you select Run All |

To remove the workshop afterwards: in the main account, run `snowsight/99_remove_setup.sql` from the Git workspace. In the partner account, copy, paste and run `sql/teardown/98_teardown_partner.sql`.
