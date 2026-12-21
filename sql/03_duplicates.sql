--1
WITH duplicates AS(
	SELECT 
	event_time,
	event_type,
	product_id,
	category_id,
	category_code,
	brand,
	price,
	user_id,
	user_session,
	COUNT(*) AS cnt
	FROM raw.events
	GROUP BY event_time, event_type, product_id, category_id,category_code, brand, price, user_id, user_session
	HAVING COUNT(*) > 1
)
SELECT 
	event_type,
	COUNT(*) AS duplicates_groups,
	SUM(cnt) AS duplicates_strs,
	SUM(cnt) - COUNT(*) AS potentially_unnecessary
FROM duplicates 
GROUP BY event_type;

--2
WITH duplicates_purchase AS(
	SELECT 
	event_time,
	event_type,
	product_id,
	category_id,
	category_code,
	brand,
	price,
	user_id,
	user_session,
	COUNT(*) AS cnt
	FROM raw.events
	WHERE event_type = 'purchase'
	GROUP BY event_time, event_type, product_id, category_id,category_code, brand, price, user_id, user_session
)
SELECT
	SUM(price * cnt) AS total_revenue,
	SUM(price * cnt) - SUM(price) AS duplicate_revenue,
	SUM(price) AS adjusted_revenue,
	ROUND(100.0 *(SUM(price * cnt) - SUM(price)) / NULLIF(SUM(price * cnt),0), 4) AS duplicate_revenue_pct
	
FROM duplicates_purchase
