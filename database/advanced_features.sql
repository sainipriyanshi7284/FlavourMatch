USE FlavorMatch;

DROP PROCEDURE IF EXISTS GetRecommendations;

DELIMITER $$
CREATE PROCEDURE GetRecommendations(
    IN p_member_id INT,
    IN p_healthy_only INT
)
BEGIN
    SELECT 
        f.food_id,
        f.food_name,
        f.cuisine_type,
        f.calories,
        f.health_category,
        f.description,
        CASE 
            WHEN mp.preference_type = 'Like' THEN 2
            ELSE 1
        END AS recommendation_score,
        CASE
            WHEN mp.preference_type = 'Like' THEN 'Member Favorite'
            WHEN f.health_category = 'Healthy' THEN 'Healthy & Balanced'
            ELSE 'Recommended Dish'
        END AS reason
    FROM foods f
    LEFT JOIN member_preferences mp 
        ON f.food_id = mp.food_id 
        AND mp.member_id = p_member_id
    WHERE 
        (mp.preference_type IS NULL OR mp.preference_type != 'Dislike')
        AND NOT EXISTS (
            SELECT 1 
            FROM meal_logs ml
            JOIN meal_log_items mli ON ml.log_id = mli.log_id
            WHERE ml.member_id = p_member_id
              AND mli.food_id = f.food_id
              AND ml.meal_date >= DATE_SUB(CURDATE(), INTERVAL 3 DAY)
        )
        AND (
            p_healthy_only = 0 
            OR (p_healthy_only = 1 AND f.health_category = 'Healthy')
        )
    GROUP BY f.food_id, f.food_name, f.cuisine_type, f.calories, f.health_category, f.description, mp.preference_type
    ORDER BY 
        recommendation_score DESC,
        f.calories ASC,
        f.food_name ASC;
END $$
DELIMITER ;

DROP PROCEDURE IF EXISTS GetFamilyRecommendations;

DELIMITER $$
CREATE PROCEDURE GetFamilyRecommendations(
    IN p_family_id INT,
    IN p_healthy_only INT
)
BEGIN
    SELECT 
        f.food_id,
        f.food_name,
        f.cuisine_type,
        f.calories,
        f.health_category,
        f.description,
        COUNT(CASE WHEN mp.preference_type = 'Like' THEN 1 END) AS family_likes_count,
        CASE 
            WHEN COUNT(CASE WHEN mp.preference_type = 'Like' THEN 1 END) > 0 THEN 'Loved by family members'
            WHEN f.health_category = 'Healthy' THEN 'Healthy & nutritious for everyone'
            ELSE 'Great family choice'
        END AS reason
    FROM foods f
    LEFT JOIN (
        SELECT mp_sub.food_id, mp_sub.preference_type
        FROM member_preferences mp_sub
        JOIN members m_sub ON mp_sub.member_id = m_sub.member_id
        WHERE m_sub.family_id = p_family_id
    ) mp ON f.food_id = mp.food_id
    WHERE 
        NOT EXISTS (
            SELECT 1 
            FROM member_preferences mp_dislike
            JOIN members m_dislike ON mp_dislike.member_id = m_dislike.member_id
            WHERE m_dislike.family_id = p_family_id
              AND mp_dislike.food_id = f.food_id
              AND mp_dislike.preference_type = 'Dislike'
        )
        AND NOT EXISTS (
            SELECT 1
            FROM meal_logs ml
            JOIN members m_log ON ml.member_id = m_log.member_id
            JOIN meal_log_items mli ON ml.log_id = mli.log_id
            WHERE m_log.family_id = p_family_id
              AND mli.food_id = f.food_id
              AND ml.meal_date >= DATE_SUB(CURDATE(), INTERVAL 3 DAY)
        )
        AND (
            p_healthy_only = 0
            OR (p_healthy_only = 1 AND f.health_category = 'Healthy')
        )
    GROUP BY 
        f.food_id, f.food_name, f.cuisine_type, f.calories, f.health_category, f.description
    ORDER BY 
        family_likes_count DESC,
        f.calories ASC;
END $$
DELIMITER ;

CREATE OR REPLACE VIEW view_detailed_meal_history AS
SELECT 
    ml.log_id,
    fam.family_id,
    fam.family_name,
    m.member_id,
    m.member_name,
    ml.meal_date,
    ml.meal_type,
    mli.item_id,
    f.food_id,
    f.food_name,
    f.cuisine_type,
    f.calories,
    f.health_category,
    mli.quantity
FROM meal_logs ml
INNER JOIN members m ON ml.member_id = m.member_id
INNER JOIN families fam ON m.family_id = fam.family_id
INNER JOIN meal_log_items mli ON ml.log_id = mli.log_id
INNER JOIN foods f ON mli.food_id = f.food_id;

CREATE OR REPLACE VIEW view_member_preference_summary AS
SELECT 
    m.member_id,
    m.member_name,
    m.family_id,
    SUM(CASE WHEN mp.preference_type = 'Like' THEN 1 ELSE 0 END) AS total_likes,
    SUM(CASE WHEN mp.preference_type = 'Dislike' THEN 1 ELSE 0 END) AS total_dislikes,
    COUNT(mp.preference_id) AS total_preferences_marked
FROM members m
LEFT JOIN member_preferences mp ON m.member_id = mp.member_id
GROUP BY m.member_id, m.member_name, m.family_id;

DROP TRIGGER IF EXISTS trg_before_member_insert;
DELIMITER $$
CREATE TRIGGER trg_before_member_insert
BEFORE INSERT ON members
FOR EACH ROW
BEGIN
    IF NEW.age <= 0 OR NEW.age > 120 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Invalid Age: Member age must be between 1 and 120 years.';
    END IF;
END $$
DELIMITER ;

DROP TRIGGER IF EXISTS trg_before_food_insert;
DELIMITER $$
CREATE TRIGGER trg_before_food_insert
BEFORE INSERT ON foods
FOR EACH ROW
BEGIN
    IF NEW.calories < 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Calories cannot be negative.';
    END IF;
END $$
DELIMITER ;
