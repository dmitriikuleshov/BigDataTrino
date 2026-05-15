DROP TABLE IF EXISTS clickhouse.analytics.report_product_sales;
DROP TABLE IF EXISTS clickhouse.analytics.report_customer_sales;
DROP TABLE IF EXISTS clickhouse.analytics.report_time_sales;
DROP TABLE IF EXISTS clickhouse.analytics.report_store_sales;
DROP TABLE IF EXISTS clickhouse.analytics.report_supplier_sales;
DROP TABLE IF EXISTS clickhouse.analytics.report_product_quality;

CREATE TABLE clickhouse.analytics.report_product_sales AS
SELECT dp.name AS product_name,
       dpc.name AS product_category,
       SUM(fs.quantity) AS total_quantity_sold,
       COUNT(*) AS orders_count,
       SUM(fs.total_price) AS total_revenue,
       AVG(dp.rating) AS avg_rating,
       SUM(dp.reviews) AS total_reviews,
       RANK() OVER (ORDER BY SUM(fs.quantity) DESC) AS quantity_rank,
       RANK() OVER (ORDER BY SUM(fs.total_price) DESC) AS revenue_rank
FROM clickhouse.analytics.fact_sale fs
JOIN clickhouse.analytics.dim_product dp ON dp.id = fs.product_id
JOIN clickhouse.analytics.dim_product_category dpc ON dpc.id = dp.category_id
GROUP BY dp.name, dpc.name;

CREATE TABLE clickhouse.analytics.report_customer_sales AS
WITH customer_sales AS (
    SELECT dc.id AS customer_id,
           dc.first_name,
           dc.last_name,
           dc.email,
           dl.country,
           COUNT(*) AS orders_count,
           SUM(fs.total_price) AS total_purchases,
           AVG(fs.total_price) AS average_check
    FROM clickhouse.analytics.fact_sale fs
    JOIN clickhouse.analytics.dim_customer dc ON dc.id = fs.customer_id
    JOIN clickhouse.analytics.dim_location dl ON dl.id = dc.location_id
    GROUP BY dc.id, dc.first_name, dc.last_name, dc.email, dl.country
)
SELECT *,
       COUNT(*) OVER (PARTITION BY country) AS customers_in_country,
       RANK() OVER (ORDER BY total_purchases DESC) AS purchase_rank
FROM customer_sales;

CREATE TABLE clickhouse.analytics.report_time_sales AS
SELECT YEAR(date) AS sale_year,
       MONTH(date) AS sale_month,
       COUNT(*) AS orders_count,
       SUM(quantity) AS total_quantity_sold,
       SUM(total_price) AS total_revenue,
       AVG(total_price) AS average_order_amount
FROM clickhouse.analytics.fact_sale
GROUP BY YEAR(date), MONTH(date);

CREATE TABLE clickhouse.analytics.report_store_sales AS
SELECT ds.name AS store_name,
       dl.city,
       dl.country,
       COUNT(*) AS orders_count,
       SUM(fs.quantity) AS total_quantity_sold,
       SUM(fs.total_price) AS total_revenue,
       AVG(fs.total_price) AS average_check,
       RANK() OVER (ORDER BY SUM(fs.total_price) DESC) AS revenue_rank
FROM clickhouse.analytics.fact_sale fs
JOIN clickhouse.analytics.dim_store ds ON ds.id = fs.store_id
JOIN clickhouse.analytics.dim_location dl ON dl.id = ds.location_id
GROUP BY ds.name, dl.city, dl.country;

CREATE TABLE clickhouse.analytics.report_supplier_sales AS
SELECT ds.name AS supplier_name,
       dl.country,
       COUNT(*) AS orders_count,
       SUM(fs.quantity) AS total_quantity_sold,
       SUM(fs.total_price) AS total_revenue,
       AVG(dp.price) AS average_product_price,
       RANK() OVER (ORDER BY SUM(fs.total_price) DESC) AS revenue_rank
FROM clickhouse.analytics.fact_sale fs
JOIN clickhouse.analytics.dim_supplier ds ON ds.id = fs.supplier_id
JOIN clickhouse.analytics.dim_location dl ON dl.id = ds.location_id
JOIN clickhouse.analytics.dim_product dp ON dp.id = fs.product_id
GROUP BY ds.name, dl.country;

CREATE TABLE clickhouse.analytics.report_product_quality AS
WITH product_quality AS (
    SELECT dp.name AS product_name,
           dpc.name AS product_category,
           AVG(dp.rating) AS rating,
           SUM(dp.reviews) AS reviews,
           COUNT(*) AS orders_count,
           SUM(fs.quantity) AS total_quantity_sold,
           SUM(fs.total_price) AS total_revenue
    FROM clickhouse.analytics.fact_sale fs
    JOIN clickhouse.analytics.dim_product dp ON dp.id = fs.product_id
    JOIN clickhouse.analytics.dim_product_category dpc ON dpc.id = dp.category_id
    GROUP BY dp.name, dpc.name
),
quality_correlation AS (
    SELECT CORR(rating, CAST(total_quantity_sold AS double)) AS rating_sales_correlation
    FROM product_quality
)
SELECT pq.*,
       qc.rating_sales_correlation,
       RANK() OVER (ORDER BY pq.rating DESC) AS best_rating_rank,
       RANK() OVER (ORDER BY pq.rating ASC) AS worst_rating_rank,
       RANK() OVER (ORDER BY pq.reviews DESC) AS reviews_rank
FROM product_quality pq
CROSS JOIN quality_correlation qc;
