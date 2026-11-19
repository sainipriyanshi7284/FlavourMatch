from flask import Blueprint, request, jsonify, session
from db import get_db_connection
from mysql.connector import Error

analytics_bp = Blueprint('analytics', __name__)

@analytics_bp.route('/', methods=['GET'])
def get_analytics():
    """
    Analytics Dashboard.
    CRITICAL DBMS REQUIREMENTS:
    - Demonstrates SQL aggregate functions (COUNT, SUM, AVG, ROUND)
    - GROUP BY and HAVING clauses
    - Multi-table JOINs
    - No fake or hardcoded statistics; everything derived live from MySQL.
    """
    family_id = request.args.get('family_id') or session.get('family_id')
    member_id = request.args.get('member_id') or session.get('member_id')

    if not family_id and not member_id:
        return jsonify({"error": "Family or member session required"}), 401

    conn = None
    try:
        conn = get_db_connection()
        cursor = conn.cursor(dictionary=True)

        # 1. Total meals logged and healthy vs junk count
        summary_query = """
            SELECT 
                COUNT(DISTINCT ml.log_id) AS total_meals,
                COUNT(mli.item_id) AS total_food_items,
                SUM(CASE WHEN f.health_category = 'Healthy' THEN 1 ELSE 0 END) AS healthy_count,
                SUM(CASE WHEN f.health_category = 'Moderate' THEN 1 ELSE 0 END) AS moderate_count,
                SUM(CASE WHEN f.health_category = 'Junk' THEN 1 ELSE 0 END) AS junk_count
            FROM meal_logs ml
            JOIN members m ON ml.member_id = m.member_id
            JOIN meal_log_items mli ON ml.log_id = mli.log_id
            JOIN foods f ON mli.food_id = f.food_id
            WHERE m.family_id = %s
        """
        cursor.execute(summary_query, (family_id,))
        summary_stat = cursor.fetchone() or {
            "total_meals": 0, "total_food_items": 0, "healthy_count": 0, "moderate_count": 0, "junk_count": 0
        }

        # 2. Most frequently eaten foods (GROUP BY with HAVING and ORDER BY)
        top_foods_query = """
            SELECT 
                f.food_id,
                f.food_name,
                f.cuisine_type,
                f.health_category,
                COUNT(mli.item_id) AS times_eaten
            FROM meal_log_items mli
            JOIN foods f ON mli.food_id = f.food_id
            JOIN meal_logs ml ON mli.log_id = ml.log_id
            JOIN members m ON ml.member_id = m.member_id
            WHERE m.family_id = %s
            GROUP BY f.food_id, f.food_name, f.cuisine_type, f.health_category
            HAVING COUNT(mli.item_id) > 0
            ORDER BY times_eaten DESC, f.food_name ASC
            LIMIT 5
        """
        cursor.execute(top_foods_query, (family_id,))
        top_foods = cursor.fetchall()

        # 3. Health category percentage breakdown
        category_dist_query = """
            SELECT 
                f.health_category,
                COUNT(mli.item_id) AS count,
                ROUND(COUNT(mli.item_id) * 100.0 / NULLIF((
                    SELECT COUNT(*) 
                    FROM meal_log_items mli2 
                    JOIN meal_logs ml2 ON mli2.log_id = ml2.log_id 
                    JOIN members m2 ON ml2.member_id = m2.member_id 
                    WHERE m2.family_id = %s
                ), 0), 1) AS percentage
            FROM meal_log_items mli
            JOIN foods f ON mli.food_id = f.food_id
            JOIN meal_logs ml ON mli.log_id = ml.log_id
            JOIN members m ON ml.member_id = m.member_id
            WHERE m.family_id = %s
            GROUP BY f.health_category
        """
        cursor.execute(category_dist_query, (family_id, family_id))
        category_dist = cursor.fetchall()

        # 4. Member-wise breakdown
        members_stat_query = """
            SELECT 
                m.member_id,
                m.member_name,
                COUNT(DISTINCT ml.log_id) AS meals_logged,
                COUNT(mli.item_id) AS items_logged,
                SUM(CASE WHEN f.health_category = 'Healthy' THEN 1 ELSE 0 END) AS healthy_meals
            FROM members m
            LEFT JOIN meal_logs ml ON m.member_id = ml.member_id
            LEFT JOIN meal_log_items mli ON ml.log_id = mli.log_id
            LEFT JOIN foods f ON mli.food_id = f.food_id
            WHERE m.family_id = %s
            GROUP BY m.member_id, m.member_name
            ORDER BY meals_logged DESC
        """
        cursor.execute(members_stat_query, (family_id,))
        member_stats = cursor.fetchall()

        # 5. Member food preferences count (Favorites & Dislikes)
        pref_summary_query = """
            SELECT 
                mp.preference_type,
                COUNT(*) AS count
            FROM member_preferences mp
            JOIN members m ON mp.member_id = m.member_id
            WHERE m.family_id = %s
            GROUP BY mp.preference_type
        """
        cursor.execute(pref_summary_query, (family_id,))
        pref_summary = cursor.fetchall()

        cursor.close()

        return jsonify({
            "summary": summary_stat,
            "top_foods": top_foods,
            "category_distribution": category_dist,
            "member_statistics": member_stats,
            "preferences_summary": pref_summary
        }), 200

    except Error as e:
        return jsonify({"error": f"Database error: {str(e)}"}), 500
    finally:
        if conn and conn.is_connected():
            conn.close()

