-- =====================================================================
-- 01 · STAGING: limpieza de los datos
-- Fuente: bigquery-public-data.thelook_ecommerce (dataset público de Google)
-- Ejecuta todo este archivo de una vez en el editor de BigQuery.
-- =====================================================================

CREATE SCHEMA IF NOT EXISTS thelook_analytics
OPTIONS (location = 'US');


-- Pedidos: una fila por pedido.
-- · estado en minúsculas y sin duplicados
-- · se excluyen pedidos creados en el futuro
-- · fechas de entrega o devolución en el futuro se dejan vacías (NULL):
--   el dataset público genera esas fechas sumando días sin tope, así que
--   un pedido de ayer puede traer una entrega "de la próxima semana"
CREATE OR REPLACE TABLE thelook_analytics.stg_orders AS
SELECT
    order_id,
    user_id,
    LOWER(status)                                               AS status,
    created_at,
    IF(delivered_at <= CURRENT_TIMESTAMP(), delivered_at, NULL) AS delivered_at,
    IF(returned_at  <= CURRENT_TIMESTAMP(), returned_at,  NULL) AS returned_at
FROM `bigquery-public-data.thelook_ecommerce.orders`
WHERE created_at <= CURRENT_TIMESTAMP()
QUALIFY ROW_NUMBER() OVER (PARTITION BY order_id ORDER BY created_at) = 1;


-- Líneas de pedido: una fila por producto vendido.
-- · se excluyen precios nulos o negativos
-- · solo líneas de pedidos que pasaron la limpieza (así pedidos y líneas cuadran)
CREATE OR REPLACE TABLE thelook_analytics.stg_order_items AS
SELECT
    id                   AS order_item_id,
    order_id,
    user_id,
    product_id,
    LOWER(status)        AS status,
    created_at,
    ROUND(sale_price, 2) AS sale_price
FROM `bigquery-public-data.thelook_ecommerce.order_items`
WHERE sale_price >= 0
  AND order_id IN (SELECT order_id FROM thelook_analytics.stg_orders)   -- solo pedidos válidos
QUALIFY ROW_NUMBER() OVER (PARTITION BY id ORDER BY created_at) = 1;


-- Productos: una fila por producto.
-- · categoría vacía → 'Sin dato'
CREATE OR REPLACE TABLE thelook_analytics.stg_products AS
SELECT
    id                                          AS product_id,
    name                                        AS product_name,
    COALESCE(NULLIF(TRIM(category), ''), 'Sin dato') AS category,
    department,
    ROUND(cost, 2)                              AS cost
FROM `bigquery-public-data.thelook_ecommerce.products`;


-- Clientes: una fila por cliente.
-- · NO se copian nombres, correo ni dirección (datos personales)
CREATE OR REPLACE TABLE thelook_analytics.stg_users AS
SELECT
    id            AS user_id,
    age,
    gender,
    country,
    traffic_source
FROM `bigquery-public-data.thelook_ecommerce.users`;
