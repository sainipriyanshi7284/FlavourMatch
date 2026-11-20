from flask import Blueprint, request, jsonify, session
from db import get_db_connection
from mysql.connector import Error

recommendations_bp = Blueprint('recommendations', __name__)

@recommendations_bp.route('/individual', methods=['GET'])
def get_individual_recommendations():
    """
    Get personalized recommendations for a specific member.
    CRITICAL DBMS REQUIREMENT: Calls the MySQL Stored Procedure `GetRecommendations`.
    Fallback SQL query is also available if stored procedure was not yet loaded.
    Logic:
      1. Prioritize foods marked as 'Like'
      2. Exclude foods marked as 'Dislike'
      3. Exclude foods eaten during the previous 3 days
      4. Provide Healthy Only filter (or unrestricted when disabled)
      5. Include neutral suitable foods
    """
    member_id = request.args.get('member_id') or session.get('member_id')
    healthy_only = 1 if request.args.get('healthy_only', 'false').lower() in ['true', '1'] else 0

    if not member_id:
        return jsonify({"error": "Member ID is required for personalized recommendations"}), 400

    conn = None
    try:
        conn = get_db_connection()
        cursor = conn.cursor(dictionary=True)

        try:
            # 1. Primary approach: CALL stored procedure GetRecommendations
            cursor.callproc('GetRecommendations', [int(member_id), healthy_only])
            # Fetch results from stored procedure cursor
            recommendations = []
            for result in cursor.stored_results():
                recommendations = result.fetchall()
        except Error as sp_err:
            # Direct SQL fallback executing the exact stored procedure logic
            print(f"[DBMS Notice] Fallback to direct SQL for recommendations: {sp_err}")
            query = """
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
                    AND mp.member_id = %s
                WHERE 
                    (mp.preference_type IS NULL OR mp.preference_type != 'Dislike')
                    AND NOT EXISTS (
                        SELECT 1 
                        FROM meal_logs ml
                        JOIN meal_log_items mli ON ml.log_id = mli.log_id
                        WHERE ml.member_id = %s
                          AND mli.food_id = f.food_id
                          AND ml.meal_date >= DATE_SUB(CURDATE(), INTERVAL 3 DAY)
                    )
                    AND (
                        %s = 0 
                        OR (%s = 1 AND f.health_category = 'Healthy')
                    )
                GROUP BY f.food_id, f.food_name, f.cuisine_type, f.calories, f.health_category, f.description, mp.preference_type
                ORDER BY 
                    recommendation_score DESC,
                    f.calories ASC,
                    f.food_name ASC
            """
            cursor.execute(query, (int(member_id), int(member_id), healthy_only, healthy_only))
            recommendations = cursor.fetchall()

        cursor.close()

        return jsonify({
            "member_id": member_id,
            "healthy_only": bool(healthy_only),
            "recommendations": recommendations
        }), 200

    except Error as e:
        return jsonify({"error": f"Database error: {str(e)}"}), 500
    finally:
        if conn and conn.is_connected():
            conn.close()

@recommendations_bp.route('/family', methods=['GET'])
def get_family_recommendations():
    """
    Get family-wide recommendations.
    CRITICAL DBMS REQUIREMENT:
      - Exclude foods disliked by ANY family member (NOT EXISTS correlated subquery)
      - Avoid recently eaten dishes by ANY family member (past 3 days)
      - Prioritize foods liked by family members
    """
    family_id = request.args.get('family_id') or session.get('family_id')
    healthy_only = 1 if request.args.get('healthy_only', 'false').lower() in ['true', '1'] else 0

    if not family_id:
        return jsonify({"error": "Family ID is required for family recommendations"}), 400

    conn = None
    try:
        conn = get_db_connection()
        cursor = conn.cursor(dictionary=True)

        try:
            # Attempt to call Stored Procedure GetFamilyRecommendations
            cursor.callproc('GetFamilyRecommendations', [int(family_id), healthy_only])
            recommendations = []
            for result in cursor.stored_results():
                recommendations = result.fetchall()
        except Error as sp_err:
            print(f"[DBMS Notice] Fallback to direct SQL for family recommendations: {sp_err}")
            query = """
                SELECT 
                    f.food_id,
                    f.food_name,
                    f.cuisine_type,
                    f.calories,
                    f.health_category,
                    f.description,
                    COUNT(CASE WHEN mp.preference_type = 'Like' THEN 1 END) AS family_likes_count,
                    CASE 
                        WHEN COUNT(CASE WHEN mp.preference_type = 'Like' THEN 1 END) > 0 THEN 'Loved by most family members'
                        WHEN f.health_category = 'Healthy' THEN 'Healthy & nutritious for everyone'
                        ELSE 'Family favorite choice'
                    END AS reason
                FROM foods f
                LEFT JOIN (
                    SELECT mp_sub.food_id, mp_sub.preference_type
                    FROM member_preferences mp_sub
                    JOIN members m_sub ON mp_sub.member_id = m_sub.member_id
                    WHERE m_sub.family_id = %s
                ) mp ON f.food_id = mp.food_id
                WHERE 
                    -- Exclude dishes disliked by ANY member of this family
                    NOT EXISTS (
                        SELECT 1 
                        FROM member_preferences mp_dislike
                        JOIN members m_dislike ON mp_dislike.member_id = m_dislike.member_id
                        WHERE m_dislike.family_id = %s
                          AND mp_dislike.food_id = f.food_id
                          AND mp_dislike.preference_type = 'Dislike'
                    )
                    -- Avoid dishes eaten by ANY member of this family in past 3 days
                    AND NOT EXISTS (
                        SELECT 1
                        FROM meal_logs ml
                        JOIN members m_log ON ml.member_id = m_log.member_id
                        JOIN meal_log_items mli ON ml.log_id = mli.log_id
                        WHERE m_log.family_id = %s
                          AND mli.food_id = f.food_id
                          AND ml.meal_date >= DATE_SUB(CURDATE(), INTERVAL 3 DAY)
                    )
                    -- Health filter
                    AND (
                        %s = 0
                        OR (%s = 1 AND f.health_category = 'Healthy')
                    )
                GROUP BY 
                    f.food_id, f.food_name, f.cuisine_type, f.calories, f.health_category, f.description
                ORDER BY 
                    family_likes_count DESC,
                    f.calories ASC
            """
            cursor.execute(query, (int(family_id), int(family_id), int(family_id), healthy_only, healthy_only))
            recommendations = cursor.fetchall()

        cursor.close()

        return jsonify({
            "family_id": family_id,
            "healthy_only": bool(healthy_only),
            "recommendations": recommendations
        }), 200

    except Error as e:
        return jsonify({"error": f"Database error: {str(e)}"}), 500
    finally:
        if conn and conn.is_connected():
            conn.close()

