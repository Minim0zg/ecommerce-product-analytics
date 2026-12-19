-- Первичный анализ всех событий, загруженных в raw.events.
-- Время отображаем в UTC, чтобы границы месяца совпадали с исходным CSV.

SET TIME ZONE 'UTC';

-- 1. Объём данных, число уникальных объектов и период наблюдения.
SELECT
    COUNT(*)                       AS total_events,
    COUNT(DISTINCT e.user_id)      AS unique_users,
    COUNT(DISTINCT e.user_session) AS unique_sessions,
    COUNT(DISTINCT e.product_id)   AS unique_products,
    COUNT(DISTINCT e.category_id)  AS unique_categories,
    COUNT(DISTINCT e.brand)        AS unique_brands,
    MIN(e.event_time)              AS first_event_time,
    MAX(e.event_time)              AS last_event_time
FROM raw.events AS e;

-- 2. Доля каждого типа событий и число пользователей, совершивших его.
-- Один пользователь может участвовать в нескольких группах.
SELECT
    e.event_type,
    COUNT(*) AS event_count,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS event_share_pct,
    COUNT(DISTINCT e.user_id) AS unique_users
FROM raw.events AS e
GROUP BY e.event_type
ORDER BY event_count DESC;

-- 3. Количество и доля пропусков по каждому полю.
-- Сначала считаем NULL за один проход по таблице.
WITH missing AS (
    SELECT
        COUNT(*) AS total_events,
        COUNT(*) FILTER (WHERE event_time IS NULL)    AS event_time_nulls,
        COUNT(*) FILTER (WHERE event_type IS NULL)    AS event_type_nulls,
        COUNT(*) FILTER (WHERE product_id IS NULL)    AS product_id_nulls,
        COUNT(*) FILTER (WHERE category_id IS NULL)   AS category_id_nulls,
        COUNT(*) FILTER (WHERE category_code IS NULL) AS category_code_nulls,
        COUNT(*) FILTER (WHERE brand IS NULL)         AS brand_nulls,
        COUNT(*) FILTER (WHERE price IS NULL)         AS price_nulls,
        COUNT(*) FILTER (WHERE user_id IS NULL)       AS user_id_nulls,
        COUNT(*) FILTER (WHERE user_session IS NULL)  AS user_session_nulls
    FROM raw.events
)
-- Выводим по одной строке на поле. Шесть знаков сохраняют редкие пропуски.
SELECT
    f.column_name,
    f.null_count,
    ROUND(100.0 * f.null_count / NULLIF(m.total_events, 0), 6) AS null_pct
FROM missing AS m
CROSS JOIN LATERAL (
    VALUES
        ('event_time',    m.event_time_nulls),
        ('event_type',    m.event_type_nulls),
        ('product_id',    m.product_id_nulls),
        ('category_id',   m.category_id_nulls),
        ('category_code', m.category_code_nulls),
        ('brand',         m.brand_nulls),
        ('price',         m.price_nulls),
        ('user_id',       m.user_id_nulls),
        ('user_session',  m.user_session_nulls)
) AS f(column_name, null_count)
ORDER BY f.null_count DESC, f.column_name;

-- 4. Сколько уникальных товаров хотя бы раз встречались без кода категории
-- или бренда. Товар может попасть в оба показателя.
SELECT
    COUNT(DISTINCT product_id) FILTER (WHERE category_code IS NULL)
        AS products_missing_category_code,
    COUNT(DISTINCT product_id) FILTER (WHERE brand IS NULL)
        AS products_missing_brand
FROM raw.events;
