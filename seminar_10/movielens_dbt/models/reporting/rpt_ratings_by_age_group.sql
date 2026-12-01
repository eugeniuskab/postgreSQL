SELECT
    u.age_group,
    COUNT(f.rating_id) AS total_ratings,
    COUNT(DISTINCT f.user_id) AS unique_users,
    ROUND(AVG(f.rating), 2) AS avg_rating
FROM {{ ref('fact_rating') }} f
JOIN {{ ref('dim_user') }} u ON f.user_id = u.user_id
GROUP BY u.age_group
ORDER BY total_ratings DESC