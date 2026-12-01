SELECT
    d.year,
    d.month,
    d.month_name,
    TO_CHAR(MAKE_DATE(d.year, d.month, 1), 'YYYY-MM') AS year_month,
    COUNT(f.rating_id) AS total_ratings,
    ROUND(AVG(f.rating), 2) AS avg_rating
FROM {{ ref('fact_rating') }} f
JOIN {{ ref('dim_date') }} d ON f.date_id = d.date_id
GROUP BY d.year, d.month, d.month_name
ORDER BY d.year, d.month