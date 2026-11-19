from flask import Blueprint, request, jsonify, session
from db import get_db_connection
from mysql.connector import Error

preferences_bp = Blueprint('preferences', __name__)

@preferences_bp.route('/', methods=['POST'])
def set_preference():
    """
    Set, update, or remove a member's food preference (Like / Dislike).
    Demonstrates UPSERT (ON DUPLICATE KEY UPDATE) or Toggle behavior.
    """
    data = request.get_json() or {}
    member_id = data.get('member_id') or session.get('member_id')
    food_id = data.get('food_id')
    preference_type = data.get('preference_type')  # 'Like', 'Dislike', or 'Remove'

    if not member_id or not food_id or not preference_type:
        return jsonify({"error": "member_id, food_id, and preference_type are required"}), 400

    if preference_type not in ['Like', 'Dislike', 'Remove']:
        return jsonify({"error": "preference_type must be 'Like', 'Dislike', or 'Remove'"}), 400

    conn = None
    try:
        conn = get_db_connection()
        cursor = conn.cursor(dictionary=True)

        if preference_type == 'Remove':
            delete_query = "DELETE FROM member_preferences WHERE member_id = %s AND food_id = %s"
            cursor.execute(delete_query, (member_id, food_id))
            conn.commit()
            cursor.close()
            return jsonify({"message": "Preference removed successfully", "status": "None"}), 200

        # Check existing preference
        check_query = "SELECT preference_id, preference_type FROM member_preferences WHERE member_id = %s AND food_id = %s"
        cursor.execute(check_query, (member_id, food_id))
        existing = cursor.fetchone()

        if existing:
            if existing['preference_type'] == preference_type:
                # Toggle off if clicked same button again
                cursor.execute("DELETE FROM member_preferences WHERE preference_id = %s", (existing['preference_id'],))
                conn.commit()
                cursor.close()
                return jsonify({"message": "Preference toggled off", "status": "None"}), 200
            else:
                # Update preference type
                update_query = "UPDATE member_preferences SET preference_type = %s WHERE preference_id = %s"
                cursor.execute(update_query, (preference_type, existing['preference_id']))
                conn.commit()
                cursor.close()
                return jsonify({"message": f"Preference updated to {preference_type}", "status": preference_type}), 200
        else:
            # Insert new preference
            insert_query = "INSERT INTO member_preferences (member_id, food_id, preference_type) VALUES (%s, %s, %s)"
            cursor.execute(insert_query, (member_id, food_id, preference_type))
            conn.commit()
            cursor.close()
            return jsonify({"message": f"Food marked as {preference_type}", "status": preference_type}), 201

    except Error as e:
        if conn:
            conn.rollback()
        return jsonify({"error": f"Database error: {str(e)}"}), 500
    finally:
        if conn and conn.is_connected():
            conn.close()

@preferences_bp.route('/member/<int:member_id>', methods=['GET'])
def get_member_preferences(member_id):
    """
    Retrieve all preferences for a given member with joined food details.
    Demonstrates Many-to-Many query.
    """
    conn = None
    try:
        conn = get_db_connection()
        cursor = conn.cursor(dictionary=True)

        query = """
            SELECT 
                mp.preference_id,
                mp.member_id,
                mp.food_id,
                mp.preference_type,
                f.food_name,
                f.cuisine_type,
                f.calories,
                f.health_category
            FROM member_preferences mp
            INNER JOIN foods f ON mp.food_id = f.food_id
            WHERE mp.member_id = %s
            ORDER BY mp.preference_type ASC, f.food_name ASC
        """
        cursor.execute(query, (member_id,))
        preferences = cursor.fetchall()
        cursor.close()

        return jsonify({"preferences": preferences}), 200

    except Error as e:
        return jsonify({"error": f"Database error: {str(e)}"}), 500
    finally:
        if conn and conn.is_connected():
            conn.close()

