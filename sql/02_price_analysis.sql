-- 1. Распределение цен по всем событиям. Каждый товар учитывается
-- столько раз, сколько событий с ним записано в raw.events.
SELECT
    MIN(e.price) AS min_price,
    MIN(e.price) FILTER (WHERE e.price <> 0) AS min_price_not_zero,
    MAX(e.price) AS max_price,
    ROUND(AVG(e.price), 2) AS avg_price,
    ROUND((PERCENTILE_CONT(0.50) WITHIN GROUP (ORDER BY e.price))::numeric, 2) AS median_price,
    ROUND((PERCENTILE_CONT(0.25) WITHIN GROUP (ORDER BY e.price))::numeric, 2) AS p25_price,
    ROUND((PERCENTILE_CONT(0.75) WITHIN GROUP (ORDER BY e.price))::numeric, 2) AS p75_price,
    ROUND((PERCENTILE_CONT(0.95) WITHIN GROUP (ORDER BY e.price))::numeric, 2) AS p95_price,
    ROUND((PERCENTILE_CONT(0.99) WITHIN GROUP (ORDER BY e.price))::numeric, 2) AS p99_price
FROM raw.events AS e;

-- 2. Проверяем нулевые и отрицательные цены по всем событиям.
-- Для нулевых цен отдельно считаем уникальные товары и события покупки.
WITH stats AS (
    SELECT
        COUNT(*) AS total_events,
        COUNT(*) FILTER (WHERE e.price = 0) AS zero_prices_count,
        COUNT(*) FILTER (WHERE e.price < 0) AS negative_prices_count,
        COUNT(DISTINCT e.product_id) FILTER (WHERE e.price = 0) AS products_with_zero_price,
        COUNT(*) FILTER (WHERE e.price = 0 AND e.event_type = 'purchase') AS zero_price_purchases
    FROM raw.events AS e
)
SELECT
    *,
    ROUND(100.0 * s.zero_prices_count / NULLIF(s.total_events, 0), 4) AS zero_prices_pct
FROM stats AS s;

--2.1 анализ цен по группам always_zero, sometimes_zero, never_zero
WITH product_stats AS (
	SELECT
		e.product_id,
		MIN(e.price) AS min_price,
		MAX(e.price) AS max_price,
		COUNT(*) AS events_count,
		COUNT(*) FILTER (WHERE e.event_type = 'view') AS views,
		COUNT(*) FILTER (WHERE e.event_type = 'cart') AS carts,
		COUNT(*) FILTER (WHERE e.event_type = 'purchase') AS purchases
	FROM raw.events e
	GROUP BY e.product_id
),

product_groups AS (
	SELECT 
		i.events_count AS events_count,
		i.views AS views,
		i.carts AS carts,
		i.purchases AS purchases,
		CASE
			WHEN i.min_price = 0 AND i.max_price = 0 THEN 'always_zero'
			WHEN i.min_price = 0 AND i.max_price <> 0 THEN 'sometimes_zero'
			ELSE 'never_zero'
		END AS price_group
	FROM product_stats AS i
)
SELECT
	price_group,
	COUNT(*) AS products_count,
	ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER(),2) AS products_pct,
	SUM(p.events_count) AS events_count,
	SUM(p.views) AS views,
	SUM(p.carts) AS carts,
	SUM(p.purchases) AS purchases
FROM product_groups AS p
GROUP BY p.price_group;

--3 анализ цен по event_type
SELECT
	e.event_type,
	COUNT(*) AS events_count,
	ROUND(AVG(e.price), 2) AS avg_price,
	MIN(e.price) AS min_price,
	MAX(e.price) AS max_price,
	ROUND((PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY e.price))::numeric, 2) AS median_price,
	ROUND((PERCENTILE_CONT(0.25) WITHIN GROUP (ORDER BY e.price))::numeric, 2) AS p25_price,
	ROUND((PERCENTILE_CONT(0.75) WITHIN GROUP (ORDER BY e.price))::numeric, 2) AS p75_price,
    ROUND((PERCENTILE_CONT(0.95) WITHIN GROUP (ORDER BY e.price))::numeric, 2) AS p95_price,
    ROUND((PERCENTILE_CONT(0.99) WITHIN GROUP (ORDER BY e.price))::numeric, 2) AS p99_price
FROM raw.events e
GROUP BY e.event_type
ORDER BY events_count DESC;
