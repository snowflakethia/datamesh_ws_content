# Data Mesh and Data Products on Snowflake with SAP BDC: Part 1

Hands-on workshop material. Part 1 of 3 (Part 2: Semantic Models and Semantic Views; Part 3: Ontology and AI Agents).

**Business challenge:** how can Finance measure the open purchase order value exposed to high-risk suppliers without unrestricted access to Procurement's SAP data?

All data is synthetic. Purchase order values have no currency and use illustrative monetary units.

## Before the session

Follow [docs/PREWORK_GUIDE.md](docs/PREWORK_GUIDE.md) (about 30 to 60 minutes, browser only). You need two Snowflake accounts, provided by your instructor:

| Account | Role in the workshop |
| --- | --- |
| Main | Your company, with four domains: Procurement, Risk Intelligence, Finance and Data Governance |
| Partner | An external partner in a separate organisation (optional External Sharing lab) |

## Labs

| Lab | Topic | Guide | Solution |
| --- | --- | --- | --- |
| 0 | Readiness check and tour of the domain foundation | [labs/lab0_readiness_and_foundation.md](labs/lab0_readiness_and_foundation.md) | `sql/validation/readiness_check.sql` |
| 1 | Data as a Product | [labs/lab1_data_as_a_product.md](labs/lab1_data_as_a_product.md) | `labs/lab1_solution.sql` |
| 2 | Internal Sharing | [labs/lab2_internal_sharing.md](labs/lab2_internal_sharing.md) | `labs/lab2_solution.sql` |
| 3 | Internal Marketplace | [labs/lab3_internal_marketplace.md](labs/lab3_internal_marketplace.md) | `labs/lab3_solution.sql` |
| Optional | External Sharing (main to partner account) | [labs/lab_optional_external_sharing.md](labs/lab_optional_external_sharing.md) | `labs/lab_optional_external_sharing_solution.sql` |
| 4 | Snowflake Marketplace and Consumer Hub | [labs/lab4_marketplace_consumer_hub.md](labs/lab4_marketplace_consumer_hub.md) | in the guide |
| 5 | Federated Governance with Horizon Catalog | [labs/lab5_federated_governance.md](labs/lab5_federated_governance.md) | in the guide |
| 6 | Self-Service Data Platform with Cortex Code | [labs/lab6_cortex_code_data_product.md](labs/lab6_cortex_code_data_product.md) | `labs/lab6_solution.sql` |

Check your progress at any time with `sql/validation/lab_progress_check.sql` (one row per lab: TODO, PASS or FAIL).

The one-page takeaway is [docs/DECISION_CHEAT_SHEET.md](docs/DECISION_CHEAT_SHEET.md). If something goes wrong, see [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md).

## Repository layout

| Folder | Contents |
| --- | --- |
| `snowsight/` | The scripts you run: `00_bootstrap.sql`, `01_setup.sql`, `02_setup_partner.sql`, `99_remove_setup.sql` |
| `sql/setup/` | Setup steps called by `01_setup.sql`: roles, databases, data load, silver views, gold dynamic tables, standards |
| `sql/validation/` | Readiness check and lab progress check |
| `sql/listings/` | Organisational listing definitions, generated from the contracts |
| `sql/teardown/` | Removal scripts for the main and partner accounts |
| `data/` | SAP BDC snapshot and external data (10 CSV files, 867 rows; checksums in `data/manifest.csv`) |
| `contracts/` | Data contract template and the four product contracts |
| `labs/`, `docs/` | Lab guides and solutions; pre-work guide, cheat sheet, troubleshooting |

## Clean-up

- **Main account:** run `snowsight/99_remove_setup.sql` from the Git workspace, then delete the workspace.
- **Partner account:** copy, paste and run `sql/teardown/98_teardown_partner.sql`.

The four SAP snapshot databases are removed only if this workshop created them.
