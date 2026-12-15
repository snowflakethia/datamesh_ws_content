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

| Lab | Topic | Guide |
| --- | --- | --- |
| 0 | Readiness check and tour of the domain foundation | [labs/lab0_readiness_and_foundation.md](labs/lab0_readiness_and_foundation.md) |
| 1 | Data as a Product | to follow |
| 2 | Internal Sharing | to follow |
| 3 | Internal Marketplace | to follow |
| Optional | External Sharing (main to partner account) | to follow |
| 4 | Snowflake Marketplace and Consumer Hub | to follow |
| 5 | Federated Governance with Horizon Catalog | to follow |
| 6 | Self-Service Data Platform with Cortex Code | to follow |

## Repository layout

| Folder | Contents |
| --- | --- |
| `snowsight/` | The scripts you run: `00_bootstrap.sql`, `01_setup.sql`, `02_setup_partner.sql`, `99_remove_setup.sql` |
| `sql/setup/` | Setup steps called by `01_setup.sql`: roles, databases, data load, silver views, gold dynamic tables, standards |
| `sql/validation/` | Readiness check |
| `sql/teardown/` | Removal scripts for the main and partner accounts |
| `data/` | SAP BDC snapshot and external data (10 CSV files, 867 rows; checksums in `data/manifest.csv`) |
| `labs/`, `docs/`, `contracts/` | Lab guides, the pre-work guide and data contracts |

## Clean-up

- **Main account:** run `snowsight/99_remove_setup.sql` from the Git workspace, then delete the workspace.
- **Partner account:** copy, paste and run `sql/teardown/98_teardown_partner.sql`.

The four SAP snapshot databases are removed only if this workshop created them.
