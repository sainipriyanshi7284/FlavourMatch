from flask import Blueprint, request, jsonify, session
from db import get_db_connection
from mysql.connector import Error

foods_bp = Blueprint('foods', __name__)

@foods_bp.route('/', methods=['GET'])
def get_foods():
    """
    Get food items from the foods table.
    Supports search query, cuisine filter, and health_category filter.
    Also LEFT JOINs member_preferences if member is selected/logged in.
    """
    search = request.args.get('search', '').strip()
    cuisine = request.args.get('cuisine', '').strip()
    health_category = request.args.get('health_category', '').strip()
    member_id = request.args.get('member_id') or session.get('member_id')

    conn = None
    try:
        conn = get_db_connection()
        cursor = conn.cursor(dictionary=True)

        params = []
        where_clauses = ["1=1"]

        if search:
            where_clauses.append("(f.food_name LIKE %s OR f.description LIKE %s)")
            params.extend([f"%{search}%", f"%{search}%"])

        if cuisine and cuisine != 'All':
            where_clauses.append("f.cuisine_type = %s")
            params.append(cuisine)

        if health_category and health_category != 'All':
            where_clauses.append("f.health_category = %s")
            params.append(health_category)

        where_sql = " AND ".join(where_clauses)

        if member_id:
            # LEFT JOIN to return user's preference for each food item (GROUP BY to prevent duplicate rows if multiple preferences exist)
            query = f"""
                SELECT 
                    f.food_id,
                    f.food_name,
                    f.cuisine_type,
                    f.calories,
                    f.health_category,
                    f.description,
                    COALESCE(MAX(mp.preference_type), 'None') AS user_preference
                FROM foods f
                LEFT JOIN member_preferences mp 
                    ON f.food_id = mp.food_id AND mp.member_id = %s
                WHERE {where_sql}
                GROUP BY f.food_id, f.food_name, f.cuisine_type, f.calories, f.health_category, f.description
                ORDER BY f.food_name ASC
            """
            cursor.execute(query, [member_id] + params)
        else:
            query = f"""
                SELECT DISTINCT
                    f.food_id,
                    f.food_name,
                    f.cuisine_type,
                    f.calories,
                    f.health_category,
                    f.description,
                    'None' AS user_preference
                FROM foods f
                WHERE {where_sql}
                ORDER BY f.food_name ASC
            """
            cursor.execute(query, params)

        foods = cursor.fetchall()
        cursor.close()

        return jsonify({"foods": foods}), 200

    except Error as e:
        return jsonify({"error": f"Database error: {str(e)}"}), 500
    finally:
        if conn and conn.is_connected():
            conn.close()

@foods_bp.route('/<int:food_id>', methods=['GET'])
def get_food_detail(food_id):
    """Get single food details."""
    conn = None
    try:
        conn = get_db_connection()
        cursor = conn.cursor(dictionary=True)
        cursor.execute("SELECT * FROM foods WHERE food_id = %s", (food_id,))
        food = cursor.fetchone()
        cursor.close()

        if not food:
            return jsonify({"error": "Food item not found"}), 404

        return jsonify({"food": food}), 200

    except Error as e:
        return jsonify({"error": f"Database error: {str(e)}"}), 500
    finally:
        if conn and conn.is_connected():
            conn.close()

@foods_bp.route('/cuisines', methods=['GET'])
def get_cuisines():
    """Distinct cuisines from foods table."""
    conn = None
    try:
        conn = get_db_connection()
        cursor = conn.cursor(dictionary=True)
        cursor.execute("SELECT DISTINCT cuisine_type FROM foods ORDER BY cuisine_type ASC")
        cuisines = [r['cuisine_type'] for r in cursor.fetchall()]
        cursor.close()
        return jsonify({"cuisines": cuisines}), 200
    except Error as e:
        return jsonify({"error": f"Database error: {str(e)}"}), 500
    finally:
        if conn and conn.is_connected():
            conn.close()

