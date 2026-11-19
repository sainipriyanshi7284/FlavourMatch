-- ==============================================================================
-- FlavorMatch DBMS Academic Queries Showcase
-- This document catalogs the direct SQL queries demonstrating core database concepts
-- ==============================================================================

USE FlavorMatch;

-- 1. PRIMARY & FOREIGN KEYS, REFERENTIAL INTEGRITY
-- All tables enforce referential constraints with ON DELETE CASCADE / RESTRICT.

-- 2. ONE-TO-MANY RELATIONSHIPS
-- A family has multiple members:
SELECT f.family_name, m.member_name, m.age, m.gender
FROM families f
INNER JOIN members m ON f.family_id = m.family_id
WHERE f.family_id = 1;

-- 3. MANY-TO-MANY RELATIONSHIPS (Resolved with bridge table `member_preferences`)
-- Members <-> member_preferences <-> foods
SELECT m.member_name, f.food_name, f.cuisine_type, mp.preference_type
FROM member_preferences mp
JOIN members m ON mp.member_id = m.member_id
JOIN foods f ON mp.food_id = f.food_id
ORDER BY m.member_name;

-- 4. MULTI-TABLE INNER JOIN (Meal Logs + Items + Foods + Members)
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

-- 5. LEFT JOIN (Foods with preference status of a particular member)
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

-- 6. AGGREGATE FUNCTIONS & GROUP BY / HAVING (Analytics: Most eaten foods)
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

-- 7. GROUP BY: Healthy vs Moderate vs Junk Distribution
SELECT 
    f.health_category,
    COUNT(mli.item_id) AS total_items_consumed,
    ROUND((COUNT(mli.item_id) * 100.0 / (
        SELECT COUNT(*) 
        FROM meal_log_items mli2 
        JOIN meal_logs ml2 ON mli2.log_id = ml2.log_id 
        JOIN members m2 ON ml2.member_id = m2.member_id 
        WHERE m2.family_id = 1
    )), 1) AS percentage
FROM meal_log_items mli
JOIN foods f ON mli.food_id = f.food_id
JOIN meal_logs ml ON mli.log_id = ml.log_id
JOIN members m ON ml.member_id = m.member_id
WHERE m.family_id = 1
GROUP BY f.health_category;

-- 8. MEMBER-WISE MEAL STATISTICS (GROUP BY with Multiple Aggregations)
SELECT 
    m.member_id,
    m.member_name,
    COUNT(DISTINCT ml.log_id) AS total_meals_logged,
    COUNT(mli.item_id) AS total_food_items_eaten,
    SUM(CASE WHEN f.health_category = 'Healthy' THEN 1 ELSE 0 END) AS healthy_count,
    SUM(CASE WHEN f.health_category = 'Junk' THEN 1 ELSE 0 END) AS junk_count
FROM members m
LEFT JOIN meal_logs ml ON m.member_id = ml.member_id
LEFT JOIN meal_log_items mli ON ml.log_id = mli.log_id
LEFT JOIN foods f ON mli.food_id = f.food_id
WHERE m.family_id = 1
GROUP BY m.member_id, m.member_name;

-- 9. NESTED & CORRELATED SUBQUERIES with NOT EXISTS
-- Exclude foods eaten by member 1 in the last 3 days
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

-- 10. DATABASE TRANSACTIONS
-- START TRANSACTION;
-- INSERT INTO meal_logs (member_id, meal_date, meal_type) VALUES (1, '2026-11-19', 'Dinner');
-- SET @new_log_id = LAST_INSERT_ID();
-- INSERT INTO meal_log_items (log_id, food_id, quantity) VALUES (@new_log_id, 1, '1 Bowl');
-- INSERT INTO meal_log_items (log_id, food_id, quantity) VALUES (@new_log_id, 4, '1 Plate');
-- COMMIT;

