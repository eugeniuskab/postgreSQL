SELECT DISTINCT
    TO_CHAR(r.rated_at::DATE, 'YYYYMMDD')::INT AS date_id,
    r.rated_at::DATE AS rated_at,
    EXTRACT(DAY FROM r.rated_at)::INT AS day,
    EXTRACT(MONTH FROM r.rated_at)::INT AS month,
    EXTRACT(YEAR FROM r.rated_at)::INT AS year,
    EXTRACT(ISODOW FROM r.rated_at)::INT AS day_of_week,
    TRIM(TO_CHAR(r.rated_at, 'Day')) AS day_name,
    EXTRACT(WEEK FROM r.rated_at)::INT AS week,
    TRIM(TO_CHAR(r.rated_at, 'Month')) AS month_name,
    EXTRACT(QUARTER FROM r.rated_at)::INT AS quarter
FROM {{ ref('stg_ratings') }} r
WHERE r.rated_at IS NOT NULL