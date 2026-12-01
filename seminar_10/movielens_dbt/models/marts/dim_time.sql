SELECT DISTINCT
    TO_CHAR(r.rated_at::TIME, 'HH24MISS')::INT AS time_id,
    r.rated_at::TIME AS rated_time,
    EXTRACT(HOUR FROM r.rated_at)::INT AS hour,
    EXTRACT(MINUTE FROM r.rated_at)::INT AS minute,
    EXTRACT(SECOND FROM r.rated_at)::INT AS second,
    CASE
        WHEN EXTRACT(HOUR FROM r.rated_at) BETWEEN 6 AND 11 THEN 'Morning'
        WHEN EXTRACT(HOUR FROM r.rated_at) BETWEEN 12 AND 17 THEN 'Afternoon'
        WHEN EXTRACT(HOUR FROM r.rated_at) BETWEEN 18 AND 22 THEN 'Evening'
        ELSE 'Night'
    END AS time_of_day
FROM {{ ref('stg_ratings') }} r
WHERE r.rated_at IS NOT NULL