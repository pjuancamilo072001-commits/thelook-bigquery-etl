-- =====================================================================
-- 02 · MARTS: tablas listas para el dashboard
-- Ejecuta este archivo después de 01_staging.sql.
-- =====================================================================

-- Ventas por línea: une cada producto vendido con su categoría y costo.
-- Ingreso neto = solo líneas que no fueron canceladas ni devueltas.
CREATE OR REPLACE TABLE thelook_analytics.fct_sales AS
SELECT
    i.order_item_id,
    i.order_id,
    i.user_id,
    DATE(i.created_at)                                            AS order_date,
    i.status,
    p.category,
    p.department,
    i.sale_price,
    IF(i.status NOT IN ('cancelled', 'returned'), i.sale_price, 0) AS net_revenue,
    IF(i.status NOT IN ('cancelled', 'returned'), i.sale_price - p.cost, 0) AS margin
FROM thelook_analytics.stg_order_items AS i
LEFT JOIN thelook_analytics.stg_products AS p
    ON i.product_id = p.product_id;


-- Pedidos: una fila por pedido.
-- El dinero se suma PRIMERO por pedido y después se une. Si se uniera pedidos
-- con líneas sin agrupar, cada pedido se repetiría una vez por producto
-- (fan-out) y los totales quedarían inflados.
CREATE OR REPLACE TABLE thelook_analytics.fct_orders AS
WITH ventas_por_pedido AS (
    SELECT order_id, COUNT(*) AS items, SUM(net_revenue) AS net_revenue
    FROM thelook_analytics.fct_sales
    GROUP BY order_id
)
SELECT
    o.order_id,
    o.user_id,
    DATE(o.created_at)                                   AS order_date,
    DATE_TRUNC(DATE(o.created_at), MONTH)                AS order_month,
    o.status,
    o.returned_at IS NOT NULL                            AS is_returned,
    DATE_DIFF(DATE(o.delivered_at), DATE(o.created_at), DAY) AS delivery_days,
    COALESCE(v.items, 0)                                 AS items,
    ROUND(COALESCE(v.net_revenue, 0), 2)                 AS net_revenue
FROM thelook_analytics.stg_orders AS o
LEFT JOIN ventas_por_pedido AS v
    ON o.order_id = v.order_id;


-- Resumen mensual: KPIs de la primera página del dashboard.
CREATE OR REPLACE TABLE thelook_analytics.mart_monthly AS
SELECT
    order_month,
    COUNT(*)                                                       AS orders,
    ROUND(SUM(net_revenue), 2)                                     AS net_revenue,
    ROUND(SAFE_DIVIDE(SUM(net_revenue), COUNTIF(net_revenue > 0)), 2) AS average_ticket,
    ROUND(100 * SAFE_DIVIDE(COUNTIF(is_returned), COUNT(*)), 2)    AS return_rate_pct,
    ROUND(AVG(delivery_days), 1)                                   AS avg_delivery_days
FROM thelook_analytics.fct_orders
GROUP BY order_month;


-- Resumen por categoría: qué se vende más, qué deja más margen y qué se devuelve más.
CREATE OR REPLACE TABLE thelook_analytics.mart_category AS
SELECT
    category,
    department,
    COUNT(*)                                                     AS items_sold,
    ROUND(SUM(net_revenue), 2)                                   AS net_revenue,
    ROUND(100 * SAFE_DIVIDE(SUM(margin), SUM(net_revenue)), 2)   AS margin_pct,
    ROUND(100 * SAFE_DIVIDE(COUNTIF(status = 'returned'), COUNT(*)), 2) AS return_rate_pct
FROM thelook_analytics.fct_sales
GROUP BY category, department;
