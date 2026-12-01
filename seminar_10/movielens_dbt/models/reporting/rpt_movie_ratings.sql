SELECT
    m.movie_id,
    m.title,
    m.release_year,
    m.genre_name,
    COUNT(f.rating_id) AS total_ratings,
    ROUND(AVG(f.rating), 2) AS avg_rating
FROM {{ ref('fact_rating') }} f
JOIN {{ ref('dim_movie') }} m ON f.movie_id = m.movie_id
GROUP BY m.movie_id, m.title, m.release_year, m.genre_name
HAVING COUNT(f.rating_id) >= 50
ORDER BY avg_rating DESC, total_ratings DESC