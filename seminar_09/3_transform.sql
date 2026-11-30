-- Active: 1795502609821@@127.0.0.1@5432@movielens_elt@public
\set ON_ERROR_STOP on

CREATE SCHEMA IF NOT EXISTS gold;

CREATE TABLE IF NOT EXISTS gold.dim_user (
    user_id INT NOT NULL UNIQUE,
    gender CHAR(1) NOT NULL CHECK (gender IN ('M', 'F')),
    zip_code VARCHAR(10),
    age_group VARCHAR(20) NOT NULL,
    occupation VARCHAR(50) NOT NULL
);

CREATE TABLE IF NOT EXISTS gold.dim_movie (
    movie_id INT NOT NULL UNIQUE,
    title VARCHAR(200),
    release_year INT,
    genre_name VARCHAR(200) NOT NULL
);

CREATE TABLE IF NOT EXISTS gold.dim_date (
    date_id INT PRIMARY KEY,
    rated_at DATE NOT NULL UNIQUE,
    day INT NOT NULL,
    month INT NOT NULL,
    year INT NOT NULL,
    day_of_week INT NOT NULL,
    day_name VARCHAR(10) NOT NULL,
    week INT NOT NULL,
    month_name VARCHAR(10) NOT NULL,
    quarter INT NOT NULL
);

CREATE TABLE IF NOT EXISTS gold.dim_time (
    time_id INT PRIMARY KEY,
    rated_time TIME NOT NULL UNIQUE,
    hour INT NOT NULL,
    minute INT NOT NULL,
    second INT NOT NULL,
    time_of_day VARCHAR(15) NOT NULL
);

CREATE TABLE IF NOT EXISTS gold.fact_rating (
    rating_id INT PRIMARY KEY,
    user_id INT NOT NULL REFERENCES gold.dim_user(user_id),
    movie_id INT NOT NULL REFERENCES gold.dim_movie(movie_id),
    date_id INT NOT NULL REFERENCES gold.dim_date(date_id),
    time_id INT NOT NULL REFERENCES gold.dim_time(time_id),
    rating NUMERIC(2,1) NOT NULL CHECK (rating BETWEEN 1 AND 5),
    rating_count INT NOT NULL,
    rating_percentage INT NOT NULL
);

CREATE INDEX IF NOT EXISTS idx_fact_rating_user_id ON gold.fact_rating (user_id);
CREATE INDEX IF NOT EXISTS idx_fact_rating_movie_id ON gold.fact_rating (movie_id);
CREATE INDEX IF NOT EXISTS idx_fact_rating_date_id ON gold.fact_rating (date_id);
CREATE INDEX IF NOT EXISTS idx_fact_rating_time_id ON gold.fact_rating (time_id);

BEGIN;

TRUNCATE gold.fact_rating,
    gold.dim_user,
    gold.dim_movie,
    gold.dim_date,
    gold.dim_time;

-- 1. Заполнение dim_user
INSERT INTO gold.dim_user (
    user_id,
    gender,
    zip_code,
    age_group,
    occupation
)
SELECT
    u.user_id,
    u.gender::CHAR(1),
    u.zip_code::VARCHAR(10),
    COALESCE(a.age_group_name, 'Unknown') AS age_group,
    COALESCE(o.occupation_name, 'Unknown') AS occupation
FROM silver.stg_users u
LEFT JOIN silver.stg_age_group a ON u.age = a.age_group_id
LEFT JOIN silver.stg_occupations o ON u.occupation_id = o.occupation_id;

-- 2. Заполнение dim_movie
INSERT INTO gold.dim_movie (
    movie_id,
    title,
    release_year,
    genre_name
)
SELECT
    m.movie_id,
    m.title,
    m.release_year,
    COALESCE(STRING_AGG(g.genre_name, ', ' ORDER BY g.genre_name), 'Unknown') AS genre_name
FROM silver.stg_movies m
LEFT JOIN silver.stg_genres_movies gm ON m.movie_id = gm.movie_id
LEFT JOIN silver.stg_genres g ON gm.genre_id = g.genre_id
GROUP BY m.movie_id, m.title, m.release_year;

-- 3. Заполнение dim_date
INSERT INTO gold.dim_date (
    date_id,
    rated_at,
    day,
    month,
    year,
    day_of_week,
    day_name,
    week,
    month_name,
    quarter
)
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
FROM silver.stg_ratings r
WHERE r.rated_at IS NOT NULL;

-- 4. Заполнение dim_time
INSERT INTO gold.dim_time (
    time_id,
    rated_time,
    hour,
    minute,
    second,
    time_of_day
)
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
FROM silver.stg_ratings r
WHERE r.rated_at IS NOT NULL;

-- 5. Заполнение таблицы фактов fact_rating
INSERT INTO gold.fact_rating (
    rating_id,
    user_id,
    movie_id,
    date_id,
    time_id,
    rating,
    rating_count,
    rating_percentage
)
SELECT
    r.rating_id,
    r.user_id,
    r.movie_id,
    TO_CHAR(r.rated_at::DATE, 'YYYYMMDD')::INT AS date_id,
    TO_CHAR(r.rated_at::TIME, 'HH24MISS')::INT AS time_id,
    r.rating,
    1 AS rating_count,
    ROUND((r.rating / 5.0) * 100)::INT AS rating_percentage
FROM silver.stg_ratings r
JOIN gold.dim_user u ON r.user_id = u.user_id
JOIN gold.dim_movie m ON r.movie_id = m.movie_id
JOIN gold.dim_date d ON TO_CHAR(r.rated_at::DATE, 'YYYYMMDD')::INT = d.date_id
JOIN gold.dim_time t ON TO_CHAR(r.rated_at::TIME, 'HH24MISS')::INT = t.time_id;

COMMIT;

SELECT 'dim_user'    AS table_name, COUNT(*) AS rows FROM gold.dim_user
UNION ALL
SELECT 'dim_movie',   COUNT(*) FROM gold.dim_movie
UNION ALL
SELECT 'dim_date',    COUNT(*) FROM gold.dim_date
UNION ALL
SELECT 'dim_time',    COUNT(*) FROM gold.dim_time
UNION ALL
SELECT 'fact_rating', COUNT(*) FROM gold.fact_rating;