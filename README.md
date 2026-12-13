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

| Layer | Folder | Materialization |
|---|---|---|
| Staging | `models/staging` | view |
| Intermediate | `models/intermediate` | view |
| Marts | `models/marts` | table |
| Seeds | `seeds` | table |

## Staging conventions

- One `stg_urbancart__<table>` model per raw table: rename, cast, standardise values, de-duplicate. No joins except the state seed.
- Timestamps: `*_utc` / `*_ist` suffix says the time zone; `order_date_ist` is the business date.
- Source-data problems are fixed where the correct value is provable and flagged otherwise; rows are not dropped.

## Run

```
dbt deps
dbt build --select state_region_mapping staging
```
