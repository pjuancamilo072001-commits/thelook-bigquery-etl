-- =====================================================================
-- 03 · CONTROLES DE CALIDAD
-- Ejecuta este archivo después de 02_marts.sql.
-- Devuelve una fila por control: si filas_con_problema = 0, el control pasa.
-- =====================================================================

SELECT 'Pedidos sin duplicados' AS control,
       COUNT(*) - COUNT(DISTINCT order_id) AS filas_con_problema
FROM thelook_analytics.fct_orders

UNION ALL
SELECT 'Toda venta tiene un producto que existe',
       COUNTIF(category IS NULL)
FROM thelook_analytics.fct_sales

UNION ALL
SELECT 'Ninguna venta con precio negativo',
       COUNTIF(sale_price < 0)
FROM thelook_analytics.fct_sales

UNION ALL
SELECT 'Ninguna fecha de entrega o devolución en el futuro',
       COUNTIF(delivered_at > CURRENT_TIMESTAMP() OR returned_at > CURRENT_TIMESTAMP())
FROM thelook_analytics.stg_orders

UNION ALL
-- Reconciliación: el ingreso sumado por pedidos debe ser igual al de las líneas.
SELECT 'Ingreso por pedidos = ingreso por líneas',
       IF(ABS((SELECT SUM(net_revenue) FROM thelook_analytics.fct_orders)
            - (SELECT SUM(net_revenue) FROM thelook_analytics.fct_sales)) < 1, 0, 1)

ORDER BY filas_con_problema DESC;
