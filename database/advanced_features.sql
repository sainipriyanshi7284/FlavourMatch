-- ==============================================================================
-- FlavorMatch Advanced DBMS Features
-- Stored Procedures, Triggers, Views
-- Demonstrates: Stored Procedures, Views, Triggers, Correlated Subqueries,
--               EXISTS / NOT EXISTS, Set Operations
-- ==============================================================================

USE FlavorMatch;

-- ------------------------------------------------------------------------------
-- 1. STORED PROCEDURE: GetRecommendations
-- Requirements:
--   1. Prioritize foods marked as 'Like' by the given member
--   2. Exclude foods marked as 'Dislike' by this member
--   3. Exclude foods logged in meals during the previous 3 days (CURRENT_DATE - 3 DAYS)
--   4. Filter by healthy-only if p_healthy_only = 1 (health_category = 'Healthy')
--   5. Show other suitable foods even if not explicitly liked
-- ------------------------------------------------------------------------------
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
        -- Score/Priority flag:
        -- 2 = Explicitly Liked by Member
        -- 1 = Neutral (Neither liked nor disliked, good candidate)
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
    -- Join with member preferences for this member (LEFT JOIN)
    LEFT JOIN member_preferences mp 
        ON f.food_id = mp.food_id 
        AND mp.member_id = p_member_id
    WHERE 
        -- Rule 2: Exclude foods marked as Dislike by this member
        (mp.preference_type IS NULL OR mp.preference_type != 'Dislike')
        
        -- Rule 3: Exclude foods eaten by this member in the past 3 days (NOT EXISTS / Subquery)
        AND NOT EXISTS (
            SELECT 1 
            FROM meal_logs ml
            JOIN meal_log_items mli ON ml.log_id = mli.log_id
            WHERE ml.member_id = p_member_id
              AND mli.food_id = f.food_id
              AND ml.meal_date >= DATE_SUB(CURDATE(), INTERVAL 3 DAY)
        )
        
        -- Rule 4 & 5: Health filter
        AND (
            p_healthy_only = 0 
            OR (p_healthy_only = 1 AND f.health_category = 'Healthy')
        )
    ORDER BY 
        recommendation_score DESC,
        f.calories ASC,
        f.food_name ASC;
END $$
DELIMITER ;

-- ------------------------------------------------------------------------------
-- 2. STORED PROCEDURE: GetFamilyRecommendations
-- Requirements:
--   1. Exclude foods disliked by ANY member of the family
--   2. Avoid dishes eaten recently by ANY member of the family (past 3 days)
--   3. Prioritize foods liked by at least one family member
-- ------------------------------------------------------------------------------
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
        -- Count how many members in this family like this dish
        COUNT(CASE WHEN mp.preference_type = 'Like' THEN 1 END) AS family_likes_count,
        CASE 
            WHEN COUNT(CASE WHEN mp.preference_type = 'Like' THEN 1 END) > 0 THEN 'Loved by family members'
            WHEN f.health_category = 'Healthy' THEN 'Healthy & nutritious for everyone'
            ELSE 'Great family choice'
        END AS reason
    FROM foods f
    -- Left join preferences of members belonging to this family
    LEFT JOIN (
        SELECT mp_sub.food_id, mp_sub.preference_type
        FROM member_preferences mp_sub
        JOIN members m_sub ON mp_sub.member_id = m_sub.member_id
        WHERE m_sub.family_id = p_family_id
    ) mp ON f.food_id = mp.food_id
    WHERE 
        -- Rule 1: Exclude foods disliked by ANY member of the family
        NOT EXISTS (
            SELECT 1 
            FROM member_preferences mp_dislike
            JOIN members m_dislike ON mp_dislike.member_id = m_dislike.member_id
            WHERE m_dislike.family_id = p_family_id
              AND mp_dislike.food_id = f.food_id
              AND mp_dislike.preference_type = 'Dislike'
        )
        -- Rule 2: Avoid dishes eaten by ANY family member in the past 3 days
        AND NOT EXISTS (
            SELECT 1
            FROM meal_logs ml
            JOIN members m_log ON ml.member_id = m_log.member_id
            JOIN meal_log_items mli ON ml.log_id = mli.log_id
            WHERE m_log.family_id = p_family_id
              AND mli.food_id = f.food_id
              AND ml.meal_date >= DATE_SUB(CURDATE(), INTERVAL 3 DAY)
        )
        -- Rule 3: Health filter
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

-- ------------------------------------------------------------------------------
-- 3. VIEWS FOR DBMS DEMONSTRATION
-- ------------------------------------------------------------------------------

-- View 1: Complete Detailed Meal Log with Member and Family Information (Multi-table JOIN)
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

-- View 2: Member Preference Summary (Aggregated View with GROUP BY)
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

-- ------------------------------------------------------------------------------
-- 4. TRIGGERS FOR DATA INTEGRITY / AUDITING
-- ------------------------------------------------------------------------------

-- Trigger 1: Prevent negative or invalid age on member registration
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

-- Trigger 2: Prevent food calories from being negative on insert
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

