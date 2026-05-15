#!/usr/bin/env bash
set -euo pipefail

clickhouse-client --query "CREATE DATABASE IF NOT EXISTS raw"

columns="
    id Nullable(String),
    customer_first_name Nullable(String),
    customer_last_name Nullable(String),
    customer_age Nullable(String),
    customer_email Nullable(String),
    customer_country Nullable(String),
    customer_postal_code Nullable(String),
    customer_pet_type Nullable(String),
    customer_pet_name Nullable(String),
    customer_pet_breed Nullable(String),
    seller_first_name Nullable(String),
    seller_last_name Nullable(String),
    seller_email Nullable(String),
    seller_country Nullable(String),
    seller_postal_code Nullable(String),
    product_name Nullable(String),
    product_category Nullable(String),
    product_price Nullable(String),
    product_quantity Nullable(String),
    sale_date Nullable(String),
    sale_customer_id Nullable(String),
    sale_seller_id Nullable(String),
    sale_product_id Nullable(String),
    sale_quantity Nullable(String),
    sale_total_price Nullable(String),
    store_name Nullable(String),
    store_location Nullable(String),
    store_city Nullable(String),
    store_state Nullable(String),
    store_country Nullable(String),
    store_phone Nullable(String),
    store_email Nullable(String),
    pet_category Nullable(String),
    product_weight Nullable(String),
    product_color Nullable(String),
    product_size Nullable(String),
    product_brand Nullable(String),
    product_material Nullable(String),
    product_description Nullable(String),
    product_rating Nullable(String),
    product_reviews Nullable(String),
    product_release_date Nullable(String),
    product_expiry_date Nullable(String),
    supplier_name Nullable(String),
    supplier_contact Nullable(String),
    supplier_email Nullable(String),
    supplier_phone Nullable(String),
    supplier_address Nullable(String),
    supplier_city Nullable(String),
    supplier_country Nullable(String)
"

for file_id in 6 7 8 9 10; do
  clickhouse-client --query "CREATE TABLE IF NOT EXISTS raw.mock_data_${file_id} (${columns}) ENGINE = MergeTree ORDER BY tuple()"
  clickhouse-client \
    --query "INSERT INTO raw.mock_data_${file_id} FORMAT CSVWithNames" \
    --input_format_csv_empty_as_default=1 \
    < "/mock_data/MOCK_DATA${file_id}.csv"
done

clickhouse-client --query "DROP VIEW IF EXISTS raw.mock_data"
clickhouse-client --query "
CREATE VIEW raw.mock_data AS
SELECT 6 AS source_file, * FROM raw.mock_data_6
UNION ALL SELECT 7 AS source_file, * FROM raw.mock_data_7
UNION ALL SELECT 8 AS source_file, * FROM raw.mock_data_8
UNION ALL SELECT 9 AS source_file, * FROM raw.mock_data_9
UNION ALL SELECT 10 AS source_file, * FROM raw.mock_data_10
"
