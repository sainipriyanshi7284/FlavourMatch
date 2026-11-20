from flask import Blueprint, request, jsonify, session
from db import get_db_connection
from mysql.connector import Error

members_bp = Blueprint('members', __name__)

@members_bp.route('/', methods=['GET'])
def get_family_members():
    """
    Get all members belonging to the logged-in family.
    Demonstrates One-to-Many query (family -> members).
    """
    family_id = session.get('family_id')
    if not family_id:
        # Check query param if passed for flexibility
        family_id = request.args.get('family_id')

    if not family_id:
        return jsonify({"error": "Unauthorized. Please login to your family account."}), 401

    conn = None
    try:
        conn = get_db_connection()
        cursor = conn.cursor(dictionary=True)

        # Multi-table calculation / LEFT JOIN with preferences count for each member
        query = """
            SELECT 
                m.member_id,
                m.family_id,
                m.member_name,
                m.age,
                m.gender,
                m.email,
                COUNT(DISTINCT mp.preference_id) AS total_preferences,
                COUNT(DISTINCT ml.log_id) AS total_meals_logged
            FROM members m
            LEFT JOIN member_preferences mp ON m.member_id = mp.member_id
            LEFT JOIN meal_logs ml ON m.member_id = ml.member_id
            WHERE m.family_id = %s
            GROUP BY m.member_id, m.family_id, m.member_name, m.age, m.gender, m.email
            ORDER BY m.member_id ASC
        """
        cursor.execute(query, (family_id,))
        members = cursor.fetchall()
        cursor.close()

        return jsonify({"members": members}), 200

    except Error as e:
        return jsonify({"error": f"Database error: {str(e)}"}), 500
    finally:
        if conn and conn.is_connected():
            conn.close()

@members_bp.route('/', methods=['POST'])
def add_family_member():
    """
    Add a new member under the logged-in family.
    Uses parameterized SQL and stores member details.
    """
    family_id = session.get('family_id')
    if not family_id:
        return jsonify({"error": "Unauthorized. Family login required."}), 401

    data = request.get_json() or {}
    member_name = data.get('member_name', '').strip()
    age = data.get('age')
    gender = data.get('gender', 'Other').strip()
    email = data.get('email', '').strip().lower()
    password = data.get('password', 'password123')

    if not member_name or age is None or not email:
        return jsonify({"error": "Name, age, and email are required"}), 400

    try:
        age = int(age)
    except ValueError:
        return jsonify({"error": "Age must be an integer"}), 400

    conn = None
    try:
        conn = get_db_connection()
        cursor = conn.cursor(dictionary=True)

        # Duplicate email check on members
        check_query = "SELECT member_id FROM members WHERE email = %s"
        cursor.execute(check_query, (email,))
        if cursor.fetchone():
            return jsonify({"error": "A member with this email already exists"}), 409

        # Check whether the column is named 'password' or 'password_hash'
        cursor.execute("SHOW COLUMNS FROM members LIKE 'password'")
        has_pwd_col = cursor.fetchone() is not None
        pwd_column = 'password' if has_pwd_col else 'password_hash'

        insert_query = f"""
            INSERT INTO members (family_id, member_name, age, gender, email, {pwd_column})
            VALUES (%s, %s, %s, %s, %s, %s)
        """
        cursor.execute(insert_query, (family_id, member_name, age, gender, email, password))
        conn.commit()

        new_member_id = cursor.lastrowid
        cursor.close()

        return jsonify({
            "message": "Member added successfully",
            "member": {
                "member_id": new_member_id,
                "family_id": family_id,
                "member_name": member_name,
                "age": age,
                "gender": gender,
                "email": email
            }
        }), 201

    except Error as e:
        if conn:
            conn.rollback()
        return jsonify({"error": f"Database error: {str(e)}"}), 500
    finally:
        if conn and conn.is_connected():
            conn.close()

@members_bp.route('/<int:member_id>', methods=['DELETE'])
def delete_family_member(member_id):
    """Delete a member under the family."""
    family_id = session.get('family_id')
    if not family_id:
        return jsonify({"error": "Unauthorized"}), 401

    conn = None
    try:
        conn = get_db_connection()
        cursor = conn.cursor(dictionary=True)

        # Verify member belongs to this family
        cursor.execute("SELECT member_id FROM members WHERE member_id = %s AND family_id = %s", (member_id, family_id))
        if not cursor.fetchone():
            return jsonify({"error": "Member not found in your family"}), 404

        cursor.execute("DELETE FROM members WHERE member_id = %s", (member_id,))
        conn.commit()
        cursor.close()

        return jsonify({"message": "Member deleted successfully"}), 200

    except Error as e:
        if conn:
            conn.rollback()
        return jsonify({"error": f"Database error: {str(e)}"}), 500
    finally:
        if conn and conn.is_connected():
            conn.close()

