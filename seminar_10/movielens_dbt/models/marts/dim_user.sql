SELECT
    u.user_id,
    u.gender::CHAR(1) AS gender,
    u.zip_code::VARCHAR(10) AS zip_code,
    COALESCE(a.age_group_name, 'Unknown') AS age_group,
    COALESCE(o.occupation_name, 'Unknown') AS occupation
FROM {{ ref('stg_users') }} u
LEFT JOIN {{ ref('stg_age_group') }} a ON u.age = a.age_group_id
LEFT JOIN {{ ref('stg_occupations') }} o ON u.occupation_id = o.occupation_id