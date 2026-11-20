USE FlavorMatch;

SELECT f.family_name, m.member_name, m.age, m.gender
FROM families f
INNER JOIN members m ON f.family_id = m.family_id
WHERE f.family_id = 1;

SELECT m.member_name, f.food_name, f.cuisine_type, mp.preference_type
FROM member_preferences mp
JOIN members m ON mp.member_id = m.member_id
JOIN foods f ON mp.food_id = f.food_id
ORDER BY m.member_name;

SELECT 
    ml.log_id,
    m.member_name,
    ml.meal_date,
    ml.meal_type,
    f.food_name,
    f.calories,
    f.health_category,
    mli.quantity
FROM meal_logs ml
INNER JOIN members m ON ml.member_id = m.member_id
INNER JOIN meal_log_items mli ON ml.log_id = mli.log_id
INNER JOIN foods f ON mli.food_id = f.food_id
WHERE m.family_id = 1
ORDER BY ml.meal_date DESC, ml.log_id DESC;

SELECT 
    f.food_id,
    f.food_name,
    f.cuisine_type,
    f.calories,
    f.health_category,
    COALESCE(mp.preference_type, 'None') AS user_preference
FROM foods f
LEFT JOIN member_preferences mp 
    ON f.food_id = mp.food_id AND mp.member_id = 1
ORDER BY f.food_name ASC;

SELECT 
    f.food_id,
    f.food_name,
    f.cuisine_type,
    f.health_category,
    COUNT(mli.item_id) AS times_eaten,
    AVG(f.calories) AS avg_calories
FROM meal_log_items mli
JOIN foods f ON mli.food_id = f.food_id
JOIN meal_logs ml ON mli.log_id = ml.log_id
JOIN members m ON ml.member_id = m.member_id
WHERE m.family_id = 1
GROUP BY f.food_id, f.food_name, f.cuisine_type, f.health_category
HAVING COUNT(mli.item_id) >= 1
ORDER BY times_eaten DESC
LIMIT 5;

SELECT 
    f.health_category,
    COUNT(mli.item_id) AS total_items,
    ROUND(COUNT(mli.item_id) * 100.0 / (
        SELECT COUNT(*) 
        FROM meal_log_items mli2 
        JOIN meal_logs ml2 ON mli2.log_id = ml2.log_id 
        JOIN members m2 ON ml2.member_id = m2.member_id 
        WHERE m2.family_id = 1
    ), 1) AS percentage
FROM meal_log_items mli
JOIN foods f ON mli.food_id = f.food_id
JOIN meal_logs ml ON mli.log_id = ml.log_id
JOIN members m ON ml.member_id = m.member_id
WHERE m.family_id = 1
GROUP BY f.health_category;

SELECT 
    m.member_id,
    m.member_name,
    COUNT(DISTINCT ml.log_id) AS total_meals,
    COUNT(mli.item_id) AS total_food_items,
    SUM(CASE WHEN f.health_category = 'Healthy' THEN 1 ELSE 0 END) AS healthy_count,
    SUM(CASE WHEN f.health_category = 'Junk' THEN 1 ELSE 0 END) AS junk_count
FROM members m
LEFT JOIN meal_logs ml ON m.member_id = ml.member_id
LEFT JOIN meal_log_items mli ON ml.log_id = mli.log_id
LEFT JOIN foods f ON mli.food_id = f.food_id
WHERE m.family_id = 1
GROUP BY m.member_id, m.member_name;

SELECT f.food_id, f.food_name, f.calories
FROM foods f
WHERE NOT EXISTS (
    SELECT 1 
    FROM meal_logs ml
    JOIN meal_log_items mli ON ml.log_id = mli.log_id
    WHERE ml.member_id = 1
      AND mli.food_id = f.food_id
      AND ml.meal_date >= DATE_SUB(CURDATE(), INTERVAL 3 DAY)
);
