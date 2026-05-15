CREATE TABLE mock_data
(
    source_file             INTEGER NOT NULL,
    id                      TEXT,
    customer_first_name     TEXT,
    customer_last_name      TEXT,
    customer_age            TEXT,
    customer_email          TEXT,
    customer_country        TEXT,
    customer_postal_code    TEXT,
    customer_pet_type       TEXT,
    customer_pet_name       TEXT,
    customer_pet_breed      TEXT,
    seller_first_name       TEXT,
    seller_last_name        TEXT,
    seller_email            TEXT,
    seller_country          TEXT,
    seller_postal_code      TEXT,
    product_name            TEXT,
    product_category        TEXT,
    product_price           TEXT,
    product_quantity        TEXT,
    sale_date               TEXT,
    sale_customer_id        TEXT,
    sale_seller_id          TEXT,
    sale_product_id         TEXT,
    sale_quantity           TEXT,
    sale_total_price        TEXT,
    store_name              TEXT,
    store_location          TEXT,
    store_city              TEXT,
    store_state             TEXT,
    store_country           TEXT,
    store_phone             TEXT,
    store_email             TEXT,
    pet_category            TEXT,
    product_weight          TEXT,
    product_color           TEXT,
    product_size            TEXT,
    product_brand           TEXT,
    product_material        TEXT,
    product_description     TEXT,
    product_rating          TEXT,
    product_reviews         TEXT,
    product_release_date    TEXT,
    product_expiry_date     TEXT,
    supplier_name           TEXT,
    supplier_contact        TEXT,
    supplier_email          TEXT,
    supplier_phone          TEXT,
    supplier_address        TEXT,
    supplier_city           TEXT,
    supplier_country        TEXT
);

CREATE TEMP TABLE mock_data_import (LIKE mock_data INCLUDING DEFAULTS);
ALTER TABLE mock_data_import DROP COLUMN source_file;

COPY mock_data_import FROM '/mock_data/MOCK_DATA1.csv' WITH (FORMAT CSV, HEADER TRUE, DELIMITER ',', NULL '');
INSERT INTO mock_data SELECT 1, * FROM mock_data_import;
TRUNCATE mock_data_import;

COPY mock_data_import FROM '/mock_data/MOCK_DATA2.csv' WITH (FORMAT CSV, HEADER TRUE, DELIMITER ',', NULL '');
INSERT INTO mock_data SELECT 2, * FROM mock_data_import;
TRUNCATE mock_data_import;

COPY mock_data_import FROM '/mock_data/MOCK_DATA3.csv' WITH (FORMAT CSV, HEADER TRUE, DELIMITER ',', NULL '');
INSERT INTO mock_data SELECT 3, * FROM mock_data_import;
TRUNCATE mock_data_import;

COPY mock_data_import FROM '/mock_data/MOCK_DATA4.csv' WITH (FORMAT CSV, HEADER TRUE, DELIMITER ',', NULL '');
INSERT INTO mock_data SELECT 4, * FROM mock_data_import;
TRUNCATE mock_data_import;

COPY mock_data_import FROM '/mock_data/MOCK_DATA5.csv' WITH (FORMAT CSV, HEADER TRUE, DELIMITER ',', NULL '');
INSERT INTO mock_data SELECT 5, * FROM mock_data_import;

DROP TABLE mock_data_import;
