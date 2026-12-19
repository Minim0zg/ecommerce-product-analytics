-- Подготовка базы ecommerce к импорту CSV.

CREATE SCHEMA IF NOT EXISTS raw;
CREATE SCHEMA IF NOT EXISTS analytics;

CREATE TABLE IF NOT EXISTS raw.events (
    event_time     TIMESTAMPTZ,
    event_type     VARCHAR(30),
    product_id     BIGINT,
    category_id    BIGINT,
    category_code  TEXT,
    brand          TEXT,
    price          NUMERIC(12, 2),
    user_id        BIGINT,
    user_session   TEXT
);
