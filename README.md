# TheLook E-commerce · Análisis en BigQuery + Looker Studio

Proyecto en **Google Cloud** que toma los datos de una tienda online de ropa, los limpia y
los organiza con SQL en **BigQuery**, valida su calidad y los muestra en un dashboard de
**Looker Studio**.

**Stack:** Google Cloud · BigQuery · SQL · Looker Studio

## Preguntas de negocio

1. ¿Cómo evolucionan mes a mes los pedidos, el ingreso y el ticket medio?
2. ¿Qué categorías venden más, cuáles dejan más margen y cuáles se devuelven más?
3. ¿Cuántos días se demoran las entregas y qué porcentaje de pedidos se devuelve?

## Cómo está organizado

```mermaid
flowchart LR
    A[(Dataset público<br/>thelook_ecommerce)] --> B[01 Staging<br/>limpieza]
    B --> C[02 Marts<br/>tablas para el dashboard]
    C --> D{{03 Controles<br/>de calidad}}
    C --> E[Dashboard<br/>Looker Studio]
```

| Paso | Archivo | Qué hace |
|---|---|---|
| 1 | `sql/01_staging.sql` | Limpia 4 tablas: estados en minúsculas, sin duplicados, sin precios negativos, sin fechas futuras y sin datos personales. |
| 2 | `sql/02_marts.sql` | Crea `fct_sales` (una fila por producto vendido), `fct_orders` (una fila por pedido), `mart_monthly` y `mart_category`. |
| 3 | `sql/03_quality.sql` | 5 controles de calidad, incluida una reconciliación de ingresos. |

Todas las tablas quedan en el dataset `thelook_analytics`.

## Lo que encontré en los datos

**Fechas en el futuro.** El dataset público se regenera a diario y algunas fechas de entrega
y devolución quedan *después* del día de hoy. Si no se corrigen, esos pedidos cuentan como
entregados y el tiempo promedio de entrega sale falso. En staging, esas fechas se dejan
vacías (todavía no ha ocurrido la entrega), y un control de calidad lo verifica.

**Evitar ingresos inflados.** Para sumar el ingreso por pedido, primero agrupo las ventas por
pedido y después las uno con la tabla de pedidos. Si se unieran sin agrupar, cada pedido se
repetiría una vez por producto y el total quedaría inflado. El control de reconciliación
comprueba que el ingreso por pedidos sea igual al ingreso por líneas.

**Ingreso neto.** Solo cuentan las ventas que no fueron canceladas ni devueltas.

## Resultados

Ejecución del 30 de noviembre de 2026 en el sandbox de BigQuery (datos de enero de 2019 a
noviembre de 2026). Como el dataset público se regenera a diario, los números cambian un poco
en cada ejecución.

| Métrica | Valor |
|---|---|
| Pedidos analizados | 125.317 |
| Productos vendidos (líneas) | 181.439 |
| Pedidos con fechas futuras corregidas | 1.282 |
| Ingreso neto total | USD 8.104.295 |
| Ticket medio | USD 86,19 |
| Pedidos devueltos | 9,65 % |
| Días promedio de entrega | 3,99 |
| Controles de calidad que pasaron | 5 / 5 |

**Hallazgos**

- **Categorías con más ingreso:** Outerwear & Coats (USD 989.800), Jeans (USD 968.455) y
  Sweaters (USD 616.113).
- **Categorías que más se devuelven** (con más de 1.000 unidades vendidas): Maternity
  (10,6 %), Swim (10,4 %) y Sweaters (10,3 %). Sweaters está a la vez entre las que más
  venden y más se devuelven: es la primera categoría que revisaría.
- **El fan-out es real:** si se unen pedidos y líneas sin agrupar primero, el ingreso sale en
  USD 15.270.025, un **88 % más** que el valor correcto.

## Dashboard

[Ver el dashboard interactivo en Looker Studio](https://lookerstudio.google.com/reporting/e86fb84d-dff0-4bef-bad0-ba31700214b8)

![Dashboard](docs/img/dashboard.png)

Resumen mensual (pedidos, ingreso neto, ticket medio y % de devoluciones), evolución del
ingreso neto mes a mes y las 10 categorías con más ingreso. Conectado directamente a las
tablas `mart_monthly` y `mart_category` de BigQuery.

## Cómo ejecutarlo

1. Crea un proyecto gratis en [Google Cloud](https://console.cloud.google.com) y abre **BigQuery**
   (no necesitas tarjeta: funciona en el sandbox gratuito).
2. Abre un editor de consultas, pega `sql/01_staging.sql` y ejecútalo.
3. Haz lo mismo con `sql/02_marts.sql` y luego con `sql/03_quality.sql`.
4. Conecta Looker Studio a las tablas `mart_monthly` y `mart_category`.

Guía detallada: [`docs/GUIA.md`](docs/GUIA.md)

## Fuente de datos

[TheLook E-commerce](https://console.cloud.google.com/marketplace/product/bigquery-public-data/thelook-ecommerce),
dataset público y ficticio creado por Google.
