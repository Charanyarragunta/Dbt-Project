# UrbanCart dbt project

Snowflake + dbt Cloud demo for UrbanCart, a fictional Indian omnichannel retailer (120 stores, web, app).

## Environments and branches

| | Branch | dbt Cloud environment | Snowflake database | Schemas |
|---|---|---|---|---|
| Source | - | - | `URBANCART` | `RAW` (read-only for dbt) |
| Development | personal branch, e.g. `dev_sai` | Development (IDE) | `URBANCART_DEV` | `<dev schema>_STAGING`, `_INTERMEDIATE`, `_MARTS`, `_SEEDS` |
| Production | `main` | Production (target name `prod`) | `URBANCART_PROD` | `STAGING`, `INTERMEDIATE`, `MARTS`, `SEEDS` |

Workflow: build and test on your personal branch in the IDE -> PR into `main` -> merge -> production job builds `URBANCART_PROD`.
Schema naming lives in `macros/generate_schema_name.sql`.

## Layers

| Layer | Folder | Materialization | Prod schema |
|---|---|---|---|
| Staging | `models/staging/urbancart` | view | `STAGING` |
| Intermediate | `models/intermediate` | view | `INTERMEDIATE` |
| Snapshots | `snapshots` (`snp_customers`, SCD2) | snapshot | `SNAPSHOTS` |
| Core marts | `models/marts/core` (`dim_*`, `fct_*`) | table / incremental merge | `MARTS` |
| Reporting | `models/marts/reporting` (5 `mart_*`) | table | `REPORTING` |
| Seeds | `seeds` | table | `SEEDS` |

Power BI reads `MARTS` and `REPORTING` only.

## Business rules (requirements brief)

- Reporting time zone IST; web/app `order_ts` (UTC) converted before deriving the order date. Fiscal year April-March; weeks start Monday.
- Current order = latest row per `order_id` by `updated_at`, then `_extracted_at`. Valid order = status not CANCELLED / RTO.
- Valid line = quantity > 0 after removing exact duplicates; other lines go to `int_order_lines_rejected`.
- Gross = quantity x unit_price; net = gross - discount; returns value (APPROVED only) = (gross - discount) x qty returned / qty, on the original order date.
- Customer = person: CRM records sharing an email are merged, earliest signup keeps its `customer_id`.
- Every dimension has an Unknown member `-1`; facts never drop rows on a failed lookup.

## Acceptance tests

- `tests/assert_finance_control_totals.sql`: Finance control totals (seed `finance_control_totals`) to the rupee, for the current load state.
- `tests/assert_raw_row_counts_match_file_inventory.sql`: rows per RAW file = rows in the source file (seed `raw_file_row_counts`).
- `tests/assert_mart_daily_sales_reconciles_to_fct_order_lines.sql`: reporting mart = fact.

## Run

```
dbt deps
dbt build                      # seeds, snapshot, models and tests in order
dbt source freshness           # warn after 2 days, error after 7 (on _extracted_at)
dbt docs generate
```
