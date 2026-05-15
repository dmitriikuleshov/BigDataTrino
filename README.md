# BigDataTrino

Лабораторная работа №4: ETL через Trino из двух источников в модель снежинка/звезда в ClickHouse и построение отчетных витрин.

## Архитектура

- `PostgreSQL` хранит первые 5 файлов: `MOCK_DATA1.csv` ... `MOCK_DATA5.csv`.
- `ClickHouse` хранит следующие 5 файлов: `MOCK_DATA6.csv` ... `MOCK_DATA10.csv`.
- `Trino` читает оба источника, объединяет данные, строит аналитическую модель в `ClickHouse` в схеме `analytics`.
- Отчеты также создаются Trino как отдельные таблицы в `ClickHouse`.

## Запуск

```bash
docker compose up -d
```

После старта контейнеров выполнить Trino-скрипты:

```bash
./run_trino_etl.sh
```

То же самое вручную:

```bash
docker compose exec -T trino trino --file /scripts/trino/01_build_snowflake.sql
docker compose exec -T trino trino --file /scripts/trino/02_build_reports.sql
```

## Подключения

PostgreSQL:

- хост: `localhost`
- порт: `5432`
- база: `postgres`
- пользователь: `postgres`
- пароль: `postgres`
- исходная таблица: `public.mock_data`

ClickHouse:

- HTTP: `localhost:8123`
- Native: `localhost:9000`
- пользователь: `default`
- пароль: пустой
- исходная схема: `raw`
- целевая схема: `analytics`

Trino:

- URL: `http://localhost:8080`
- каталоги: `postgresql`, `clickhouse`

## Снежинка

Скрипт `scripts/trino/01_build_snowflake.sql` создает:

- `analytics.staging_sales`
- `analytics.dim_location`
- `analytics.dim_customer_pet`
- `analytics.dim_customer`
- `analytics.dim_seller`
- `analytics.dim_supplier`
- `analytics.dim_product_category`
- `analytics.dim_product_brand`
- `analytics.dim_product_material`
- `analytics.dim_product_color`
- `analytics.dim_product_size`
- `analytics.dim_product`
- `analytics.dim_store`
- `analytics.dim_pet_category`
- `analytics.fact_sale`

Ключи из разных CSV приводятся к единому диапазону через смещение `(source_file - 1) * 1000`, как в первой лабораторной работе.

## Отчеты

Скрипт `scripts/trino/02_build_reports.sql` создает 6 таблиц:

- `analytics.report_product_sales`
- `analytics.report_customer_sales`
- `analytics.report_time_sales`
- `analytics.report_store_sales`
- `analytics.report_supplier_sales`
- `analytics.report_product_quality`

Проверка в ClickHouse:

```sql
SELECT count() FROM analytics.fact_sale;
SELECT * FROM analytics.report_product_sales ORDER BY quantity_rank LIMIT 10;
SELECT * FROM analytics.report_customer_sales ORDER BY purchase_rank LIMIT 10;
SELECT * FROM analytics.report_time_sales ORDER BY sale_year, sale_month;
SELECT * FROM analytics.report_store_sales ORDER BY revenue_rank LIMIT 5;
SELECT * FROM analytics.report_supplier_sales ORDER BY revenue_rank LIMIT 5;
SELECT * FROM analytics.report_product_quality ORDER BY best_rating_rank LIMIT 10;
```
