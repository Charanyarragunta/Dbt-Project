# UrbanCart dbt project

Snowflake + dbt Cloud demo for UrbanCart, a fictional Indian omnichannel retailer (120 stores, web, app).

## Layers

| Layer | Folder | Materialization | Schema (dev / prod) |
|---|---|---|---|
| Sources | `URBANCART.RAW` | raw tables, all VARCHAR | loaded by COPY INTO |
| Staging | `models/staging` | view | `<dev>_STAGING` / `STAGING` |
| Intermediate | `models/intermediate` | view | `<dev>_INTERMEDIATE` / `INTERMEDIATE` |
| Marts | `models/marts` | table | `<dev>_MARTS` / `MARTS` |
| Seeds | `seeds` | table | `<dev>_SEEDS` / `SEEDS` |

Prod schema names apply when the dbt Cloud environment's target name is `prod` (see `macros/generate_schema_name.sql`).

## Staging conventions

- One `stg_urbancart__<table>` model per raw table: rename, cast, standardise values, de-duplicate. No joins except the state seed.
- Timestamps: `*_utc` / `*_ist` suffix says the time zone; `order_date_ist` is the business date.
- Source-data problems are fixed where the correct value is provable and flagged otherwise; rows are not dropped.

## Run

```
dbt deps
dbt build --select state_region_mapping staging
```
