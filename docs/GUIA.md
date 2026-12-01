# Guía paso a paso

Todo se hace desde el navegador. No necesitas instalar nada. Tiempo: 2 a 3 horas.

## 1. Crear el proyecto en Google Cloud (10 min)

1. Entra a <https://console.cloud.google.com> con tu cuenta de Google.
2. Arriba, haz clic en el selector de proyectos → **Proyecto nuevo** → nombre `thelook` →
   **Crear**.
3. En el buscador escribe **BigQuery** y ábrelo. Si te pide activar la API, actívala.

Sin tarjeta de crédito quedas en el **sandbox**: es gratis. Las tablas se borran solas a los
60 días; si pasa, vuelve a ejecutar los SQL.

## 2. Ejecutar los SQL (20 min)

En BigQuery haz clic en **+** (nueva consulta) y para cada archivo:

1. Copia todo el contenido de `sql/01_staging.sql`, pégalo y haz clic en **Ejecutar**.
2. Espera a que terminen todas las sentencias (verás una lista de resultados abajo).
3. Repite con `sql/02_marts.sql`.
4. Repite con `sql/03_quality.sql`: debe mostrar 5 controles con `filas_con_problema = 0`.

En el panel izquierdo, abre tu proyecto → `thelook_analytics`. Deben aparecer 8 tablas:
`stg_orders`, `stg_order_items`, `stg_products`, `stg_users`, `fct_sales`, `fct_orders`,
`mart_monthly` y `mart_category`.

**Si un control no da 0:** no lo ocultes. Investiga qué filas fallan y escríbelo en el README.
Encontrar y explicar un problema vale más en una entrevista que un proyecto perfecto.

## 3. Sacar tus resultados (15 min)

Ejecuta esta consulta y copia los números en la tabla **Resultados** del README:

```sql
SELECT
  COUNT(*)                                   AS pedidos,
  ROUND(SUM(net_revenue), 2)                 AS ingreso_neto,
  ROUND(SUM(net_revenue) / COUNTIF(net_revenue > 0), 2) AS ticket_medio,
  ROUND(100 * COUNTIF(is_returned) / COUNT(*), 2)        AS pct_devueltos
FROM thelook_analytics.fct_orders;

SELECT category, net_revenue
FROM thelook_analytics.mart_category
ORDER BY net_revenue DESC
LIMIT 5;
```

## 4. Dashboard en Looker Studio (1 hora)

1. Entra a <https://lookerstudio.google.com> → **Crear → Informe → BigQuery**.
2. Elige tu proyecto → `thelook_analytics` → `mart_monthly` → **Añadir**.
3. **Añadir datos** → agrega también `mart_category`.

Arma una página con:

| Elemento | Tabla | Cómo |
|---|---|---|
| Tarjeta: Pedidos | `mart_monthly` | Métrica `orders` (suma) |
| Tarjeta: Ingreso neto | `mart_monthly` | Métrica `net_revenue` (suma), formato moneda |
| Tarjeta: % devoluciones (promedio mensual) | `mart_monthly` | Métrica `return_rate_pct` (promedio) |
| Línea: ingreso por mes | `mart_monthly` | Dimensión `order_month`, métrica `net_revenue` |
| Barras: ingreso por categoría | `mart_category` | Dimensión `category`, métrica `net_revenue`, top 10 |
| Tabla: devoluciones por categoría | `mart_category` | `category`, `items_sold`, `return_rate_pct` |
| Filtro | `mart_category` | Lista desplegable de `department` |

Detalles que se notan:
- Cambia los nombres técnicos: `net_revenue` → "Ingreso neto", `order_month` → "Mes".
- Ponle título al informe: "TheLook E-commerce · Ventas y devoluciones".

Para publicarlo: **Compartir → Gestionar acceso → Cualquier persona con el enlace puede ver**.
Toma una captura de pantalla.

## 5. Subirlo a GitHub sin usar la terminal (15 min)

1. En GitHub: **New repository** → nombre exacto **`thelook-bigquery-etl`** → **Public** →
   **Create repository**.
2. Haz clic en **uploading an existing file**.
3. Arrastra las carpetas `sql` y `docs` y el archivo `README.md` → **Commit changes**.
4. Sube tu captura del dashboard a `docs/img/` (**Add file → Upload files**).
5. Edita el README desde GitHub (ícono del lápiz):
   - Completa la tabla **Resultados** con tus números.
   - En **Dashboard**, reemplaza el comentario por:
     `![Dashboard](docs/img/dashboard.png)` y el link de Looker Studio.
   - Borra los comentarios `<!-- ... -->`.
6. En tu perfil de GitHub: **Customize your pins** → fija el repositorio.

## 6. Estudia estas preguntas

1. **¿Qué es BigQuery?** El data warehouse de Google Cloud: guardas tablas y las consultas con
   SQL sin administrar servidores. Cobra por almacenamiento y por datos leídos.
2. **¿Proyecto, dataset y tabla?** Proyecto: el contenedor de permisos y facturación. Dataset:
   agrupa tablas (aquí `thelook_analytics`). Tabla: los datos.
3. **¿Cómo controlas el costo en BigQuery?** Leyendo solo las columnas necesarias (evitar
   `SELECT *`), y revisando antes de ejecutar cuántos datos va a procesar la consulta (aparece
   arriba a la derecha del editor).
4. **¿Qué es staging y qué es un mart?** Staging: datos limpios, cerca de la fuente. Mart:
   tablas preparadas para responder preguntas de negocio.
5. **¿Qué hace `QUALIFY ROW_NUMBER() OVER (PARTITION BY id ...) = 1`?** Numera las filas que
   tienen el mismo id y se queda con la primera: elimina duplicados.
6. **¿Qué es el fan-out?** Cuando un JOIN repite filas y los totales se inflan. Lo evité
   agrupando las ventas por pedido antes de unirlas.
7. **¿Qué encontraste en los datos?** Fechas de entrega en el futuro. Explica cómo lo
   detectaste y cómo lo corregiste.
8. **¿Qué es reconciliar?** Comprobar que un mismo total cuadra calculado de dos formas, para
   asegurar que no se perdió ni duplicó información.
9. **¿Por qué no copiaste nombres ni correos de los clientes?** Porque son datos personales y
   no se necesitan para el análisis.
10. **¿Looker o Looker Studio?** Looker Studio es gratis y para dashboards. Looker es la
    herramienta empresarial de pago, con una capa semántica (LookML) para definir las métricas
    una sola vez.
