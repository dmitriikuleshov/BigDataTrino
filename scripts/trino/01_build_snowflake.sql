CREATE SCHEMA IF NOT EXISTS clickhouse.analytics;

DROP TABLE IF EXISTS clickhouse.analytics.fact_sale;
DROP TABLE IF EXISTS clickhouse.analytics.dim_product;
DROP TABLE IF EXISTS clickhouse.analytics.dim_pet_category;
DROP TABLE IF EXISTS clickhouse.analytics.dim_store;
DROP TABLE IF EXISTS clickhouse.analytics.dim_product_size;
DROP TABLE IF EXISTS clickhouse.analytics.dim_product_color;
DROP TABLE IF EXISTS clickhouse.analytics.dim_product_material;
DROP TABLE IF EXISTS clickhouse.analytics.dim_product_brand;
DROP TABLE IF EXISTS clickhouse.analytics.dim_product_category;
DROP TABLE IF EXISTS clickhouse.analytics.dim_supplier;
DROP TABLE IF EXISTS clickhouse.analytics.dim_seller;
DROP TABLE IF EXISTS clickhouse.analytics.dim_customer;
DROP TABLE IF EXISTS clickhouse.analytics.dim_customer_pet;
DROP TABLE IF EXISTS clickhouse.analytics.dim_location;
DROP TABLE IF EXISTS clickhouse.analytics.staging_sales;

CREATE TABLE clickhouse.analytics.staging_sales AS
WITH source_data AS (
    SELECT * FROM postgresql.public.mock_data
    UNION ALL
    SELECT * FROM clickhouse.raw.mock_data
),
typed_data AS (
    SELECT
        CAST(source_file AS integer) AS source_file,
        TRY_CAST(id AS integer) AS external_id,
        customer_first_name,
        customer_last_name,
        TRY_CAST(customer_age AS integer) AS customer_age,
        customer_email,
        customer_country,
        customer_postal_code,
        customer_pet_type,
        customer_pet_name,
        customer_pet_breed,
        seller_first_name,
        seller_last_name,
        seller_email,
        seller_country,
        seller_postal_code,
        product_name,
        product_category,
        TRY_CAST(product_price AS double) AS product_price,
        TRY_CAST(product_quantity AS integer) AS product_quantity,
        CAST(TRY(date_parse(sale_date, '%c/%e/%Y')) AS date) AS sale_date,
        TRY_CAST(sale_customer_id AS integer) AS sale_customer_id,
        TRY_CAST(sale_seller_id AS integer) AS sale_seller_id,
        TRY_CAST(sale_product_id AS integer) AS sale_product_id,
        TRY_CAST(sale_quantity AS integer) AS sale_quantity,
        TRY_CAST(sale_total_price AS double) AS sale_total_price,
        store_name,
        store_location,
        store_city,
        store_state,
        store_country,
        store_phone,
        store_email,
        pet_category,
        TRY_CAST(product_weight AS double) AS product_weight,
        product_color,
        product_size,
        product_brand,
        product_material,
        product_description,
        TRY_CAST(product_rating AS double) AS product_rating,
        TRY_CAST(product_reviews AS integer) AS product_reviews,
        CAST(TRY(date_parse(product_release_date, '%c/%e/%Y')) AS date) AS product_release_date,
        CAST(TRY(date_parse(product_expiry_date, '%c/%e/%Y')) AS date) AS product_expiry_date,
        supplier_name,
        supplier_contact,
        supplier_email,
        supplier_phone,
        supplier_address,
        supplier_city,
        supplier_country
    FROM source_data
)
SELECT
    source_file,
    external_id,
    external_id + (source_file - 1) * 1000 AS customer_inner_id,
    external_id + (source_file - 1) * 1000 AS customer_pet_inner_id,
    external_id + (source_file - 1) * 1000 AS seller_inner_id,
    external_id + (source_file - 1) * 1000 AS product_inner_id,
    DENSE_RANK() OVER (ORDER BY store_email, store_name, store_phone) AS store_inner_id,
    DENSE_RANK() OVER (ORDER BY supplier_email, supplier_name, supplier_phone) AS supplier_inner_id,
    customer_first_name,
    customer_last_name,
    customer_age,
    customer_email,
    customer_country,
    customer_postal_code,
    customer_pet_type,
    customer_pet_name,
    customer_pet_breed,
    seller_first_name,
    seller_last_name,
    seller_email,
    seller_country,
    seller_postal_code,
    product_name,
    product_category,
    product_price,
    product_quantity,
    sale_date,
    sale_customer_id + (source_file - 1) * 1000 AS sale_customer_id,
    sale_seller_id + (source_file - 1) * 1000 AS sale_seller_id,
    sale_product_id + (source_file - 1) * 1000 AS sale_product_id,
    sale_quantity,
    sale_total_price,
    store_name,
    store_location,
    store_city,
    store_state,
    store_country,
    store_phone,
    store_email,
    pet_category,
    product_weight,
    product_color,
    product_size,
    product_brand,
    product_material,
    product_description,
    product_rating,
    product_reviews,
    product_release_date,
    product_expiry_date,
    supplier_name,
    supplier_contact,
    supplier_email,
    supplier_phone,
    supplier_address,
    supplier_city,
    supplier_country
FROM typed_data;

CREATE TABLE clickhouse.analytics.dim_location AS
WITH location_source AS (
    SELECT customer_country AS country, CAST(NULL AS varchar) AS city, CAST(NULL AS varchar) AS state,
           customer_postal_code AS postal_code, CAST(NULL AS varchar) AS address, CAST(NULL AS varchar) AS location_name
    FROM clickhouse.analytics.staging_sales
    UNION
    SELECT seller_country, CAST(NULL AS varchar), CAST(NULL AS varchar), seller_postal_code, CAST(NULL AS varchar), CAST(NULL AS varchar)
    FROM clickhouse.analytics.staging_sales
    UNION
    SELECT store_country, store_city, store_state, CAST(NULL AS varchar), CAST(NULL AS varchar), store_location
    FROM clickhouse.analytics.staging_sales
    UNION
    SELECT supplier_country, supplier_city, CAST(NULL AS varchar), CAST(NULL AS varchar), supplier_address, CAST(NULL AS varchar)
    FROM clickhouse.analytics.staging_sales
)
SELECT ROW_NUMBER() OVER (ORDER BY country, city, state, postal_code, address, location_name) AS id,
       country, city, state, postal_code, address, location_name
FROM location_source;

CREATE TABLE clickhouse.analytics.dim_customer_pet AS
SELECT customer_pet_inner_id AS id,
       customer_pet_name AS name,
       customer_pet_breed AS breed,
       customer_pet_type AS type
FROM clickhouse.analytics.staging_sales;

CREATE TABLE clickhouse.analytics.dim_customer AS
SELECT ss.customer_inner_id AS id,
       ss.customer_first_name AS first_name,
       ss.customer_last_name AS last_name,
       ss.customer_email AS email,
       ss.customer_age AS age,
       ss.customer_pet_inner_id AS pet_id,
       dl.id AS location_id
FROM clickhouse.analytics.staging_sales ss
JOIN clickhouse.analytics.dim_location dl
  ON dl.country = ss.customer_country
 AND dl.city IS NULL
 AND dl.state IS NULL
 AND dl.postal_code IS NOT DISTINCT FROM ss.customer_postal_code
 AND dl.address IS NULL
 AND dl.location_name IS NULL;

CREATE TABLE clickhouse.analytics.dim_seller AS
SELECT ss.seller_inner_id AS id,
       ss.seller_first_name AS first_name,
       ss.seller_last_name AS last_name,
       ss.seller_email AS email,
       dl.id AS location_id
FROM clickhouse.analytics.staging_sales ss
JOIN clickhouse.analytics.dim_location dl
  ON dl.country = ss.seller_country
 AND dl.city IS NULL
 AND dl.state IS NULL
 AND dl.postal_code IS NOT DISTINCT FROM ss.seller_postal_code
 AND dl.address IS NULL
 AND dl.location_name IS NULL;

CREATE TABLE clickhouse.analytics.dim_supplier AS
SELECT ss.supplier_inner_id AS id,
       arbitrary(ss.supplier_name) AS name,
       arbitrary(ss.supplier_contact) AS contact,
       ss.supplier_email AS email,
       arbitrary(ss.supplier_phone) AS phone,
       arbitrary(dl.id) AS location_id
FROM clickhouse.analytics.staging_sales ss
JOIN clickhouse.analytics.dim_location dl
  ON dl.country = ss.supplier_country
 AND dl.city IS NOT DISTINCT FROM ss.supplier_city
 AND dl.state IS NULL
 AND dl.postal_code IS NULL
 AND dl.address IS NOT DISTINCT FROM ss.supplier_address
 AND dl.location_name IS NULL
GROUP BY ss.supplier_inner_id, ss.supplier_email;

CREATE TABLE clickhouse.analytics.dim_product_category AS
SELECT ROW_NUMBER() OVER (ORDER BY product_category) AS id,
       product_category AS name
FROM (SELECT DISTINCT product_category FROM clickhouse.analytics.staging_sales);

CREATE TABLE clickhouse.analytics.dim_product_brand AS
SELECT ROW_NUMBER() OVER (ORDER BY product_brand) AS id,
       product_brand AS name
FROM (SELECT DISTINCT product_brand FROM clickhouse.analytics.staging_sales);

CREATE TABLE clickhouse.analytics.dim_product_material AS
SELECT ROW_NUMBER() OVER (ORDER BY product_material) AS id,
       product_material AS name
FROM (SELECT DISTINCT product_material FROM clickhouse.analytics.staging_sales);

CREATE TABLE clickhouse.analytics.dim_product_color AS
SELECT ROW_NUMBER() OVER (ORDER BY product_color) AS id,
       product_color AS name
FROM (SELECT DISTINCT product_color FROM clickhouse.analytics.staging_sales);

CREATE TABLE clickhouse.analytics.dim_product_size AS
SELECT ROW_NUMBER() OVER (ORDER BY product_size) AS id,
       product_size AS name
FROM (SELECT DISTINCT product_size FROM clickhouse.analytics.staging_sales);

CREATE TABLE clickhouse.analytics.dim_pet_category AS
SELECT ROW_NUMBER() OVER (ORDER BY pet_category) AS id,
       pet_category AS name
FROM (SELECT DISTINCT pet_category FROM clickhouse.analytics.staging_sales);

CREATE TABLE clickhouse.analytics.dim_store AS
SELECT ss.store_inner_id AS id,
       ss.store_email AS email,
       arbitrary(ss.store_name) AS name,
       arbitrary(ss.store_phone) AS phone,
       arbitrary(dl.id) AS location_id
FROM clickhouse.analytics.staging_sales ss
JOIN clickhouse.analytics.dim_location dl
  ON dl.country = ss.store_country
 AND dl.city IS NOT DISTINCT FROM ss.store_city
 AND dl.state IS NOT DISTINCT FROM ss.store_state
 AND dl.postal_code IS NULL
 AND dl.address IS NULL
 AND dl.location_name IS NOT DISTINCT FROM ss.store_location
GROUP BY ss.store_inner_id, ss.store_email;

CREATE TABLE clickhouse.analytics.dim_product AS
SELECT ss.product_inner_id AS id,
       ss.product_name AS name,
       ss.product_description AS description,
       ss.product_price AS price,
       ss.product_quantity AS quantity,
       ss.product_weight AS weight,
       ss.product_rating AS rating,
       ss.product_reviews AS reviews,
       ss.product_release_date AS release_date,
       ss.product_expiry_date AS expiry_date,
       dpc.id AS category_id,
       dpb.id AS brand_id,
       dpm.id AS material_id,
       dpco.id AS color_id,
       dps.id AS size_id
FROM clickhouse.analytics.staging_sales ss
JOIN clickhouse.analytics.dim_product_category dpc ON dpc.name = ss.product_category
JOIN clickhouse.analytics.dim_product_brand dpb ON dpb.name = ss.product_brand
JOIN clickhouse.analytics.dim_product_material dpm ON dpm.name = ss.product_material
JOIN clickhouse.analytics.dim_product_color dpco ON dpco.name = ss.product_color
JOIN clickhouse.analytics.dim_product_size dps ON dps.name = ss.product_size;

CREATE TABLE clickhouse.analytics.fact_sale AS
SELECT ss.external_id + (ss.source_file - 1) * 1000 AS id,
       ss.sale_customer_id AS customer_id,
       ss.sale_date AS date,
       ss.sale_product_id AS product_id,
       ss.sale_quantity AS quantity,
       ss.sale_seller_id AS seller_id,
       ss.store_inner_id AS store_id,
       ss.sale_total_price AS total_price,
       dpc.id AS pet_category_id,
       ss.supplier_inner_id AS supplier_id
FROM clickhouse.analytics.staging_sales ss
JOIN clickhouse.analytics.dim_pet_category dpc ON dpc.name = ss.pet_category;
