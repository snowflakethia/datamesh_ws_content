# Troubleshooting

Known limits and fixes, collected while testing the workshop in trial accounts (December 2026).

## Setup and readiness

| Symptom | Cause | Fix |
| --- | --- | --- |
| Step 3: the **API integration** list is empty | `00_bootstrap.sql` not run, or the user role is not ACCOUNTADMIN | Run Step 2; switch your user role (bottom left) to ACCOUNTADMIN; reopen the dialog |
| `Repository not found` | Typo in the URL | `https://github.com/snowflakethia/datamesh_ws_content.git` |
| A readiness row is **FAIL** | Partial setup | Run `snowsight/01_setup.sql` again; it is safe to re-run and repairs a broken account |
| `R03` or `R07` shows more rows than expected | The SAP snapshot databases existed before (for example from another workshop) and their data was changed | Setup does not reload databases it did not create. Ask the instructor, or drop the four `S4_Z*` databases and re-run setup |
| `R10` shows `ALLOWED` | Someone granted Finance access to Procurement data directly | Re-run setup (it recreates the views and removes the grant) |
| `R06` shows `SUSPENDED` | A gold dynamic table was suspended | `ALTER DYNAMIC TABLE <name> RESUME;` as the owning role, or re-run setup |
| `No active warehouse selected` | Running a statement outside the scripts | `USE WAREHOUSE WS_DM_WH;` |

## Labs

| Symptom | Cause | Fix |
| --- | --- | --- |
| A query that should be denied **succeeds** | Secondary roles are on: your ACCOUNTADMIN privileges apply too | `USE SECONDARY ROLES NONE;` before testing access, `USE SECONDARY ROLES ALL;` afterwards |
| Lab 1: `S10 ... no results yet` | Data metric functions run on a 5-minute schedule | Wait 5 minutes and run `CHECK_PRODUCT` again |
| Lab 1: `LEAD_TIME_WITHIN_POLICY` is violated | By design: 14 open orders break the 60-day policy | Nothing to fix; it is the lesson |
| Lab 3: Finance still denied right after approval | Access takes about a minute to arrive | Wait a minute and retry |
| Lab 3: `Error in secure object` right after approval | Same propagation delay | Wait a minute and retry |
| Lab 3: `Self-sharing not supported` | Tried to mount an organisational listing in the account that published it | Query it through its locator `ORGDATACLOUD$INTERNAL$<LISTING>` instead |
| Lab 3: a dynamic table over a listing fails with `Error in secure object` | Dynamic tables cannot read a listing locator in the same account | Build the consumer product as a secure view (as in the lab) |
| Lab 2 or 3: `Listing is already set for share` | A share can back only one listing | Use a separate share per listing (`_ORG_SHARE`, `_EXT_SHARE`) |
| Lab 4: `terms ... have not been accepted` | The listing's terms were not accepted | Use **Get** in Snowsight, or `CALL SYSTEM$ACCEPT_LEGAL_TERMS('DATA_EXCHANGE_LISTING', '<global_name>');` |
| Lab 4: listing `does not exist or not authorized` | Not available in your region | Use the backup dataset `GZSTZKU9FH9` (FEMA National Risk Index) |
| Lab 5: Finance product fails after the revoke | By design: Finance depends on Supplier Risk | Restore access as in the lab, then resume the suspended quality checks |
| Lab 5: `CHECK_PRODUCT` shows fewer checks after the revoke | Snowflake suspends a check while its view is invalid (`SUSPENDED_REFERENCED_VIEW_IS_INVALID`) | `ALTER VIEW ... MODIFY DATA METRIC FUNCTION ... RESUME;` |
| Lab 6: CoCo not visible | AI features not enabled in the account | Your instructor demonstrates Lab 6; run `labs/lab6_solution.sql` to get the same result |
| Lab 6: CoCo output differs from the reference | Generated SQL varies between runs | Fine if `CHECK_PRODUCT` is `COMPLIANT` and the checklist passes; otherwise run `labs/lab6_solution.sql` |
| Optional lab: the partner does not see the listing | Wrong identifier, or the accounts are in different regions | Use `ORGNAME.ACCOUNTNAME` from row `P04`; check row `P03` matches the main account region |
| Optional lab: the partner can still query after `UNPUBLISH` | Unpublishing stops new consumers only | `DROP LISTING`, revoke the view from the share, or remove the account from the listing targets |

## Removing the workshop

| Symptom | Fix |
| --- | --- |
| `99_remove_setup.sql` reports `Partial teardown` | Run it again; it continues where it stopped |
| The four `S4_Z*` databases remain | They existed before the workshop and are left in place on purpose |
| The Git workspace remains | Delete it by hand: Workspaces, `datamesh_ws_content`, then Delete |
| Marketplace terms remain accepted | Accepting terms cannot be undone and has no cost |
