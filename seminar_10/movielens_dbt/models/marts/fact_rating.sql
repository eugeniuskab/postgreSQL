SELECT
    r.rating_id,
    u.user_id,
    m.movie_id,
    d.date_id,
    t.time_id,
    r.rating,
    1 AS rating_count,
    ROUND((r.rating / 5.0) * 100)::INT AS rating_percentage
FROM {{ ref('stg_ratings') }} r
JOIN {{ ref('dim_user') }} u ON r.user_id = u.user_id
JOIN {{ ref('dim_movie') }} m ON r.movie_id = m.movie_id
JOIN {{ ref('dim_date') }} d ON TO_CHAR(r.rated_at::DATE, 'YYYYMMDD')::INT = d.date_id
JOIN {{ ref('dim_time') }} t ON TO_CHAR(r.rated_at::TIME, 'HH24MISS')::INT = t.time_id