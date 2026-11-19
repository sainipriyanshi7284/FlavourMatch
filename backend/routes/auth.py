from flask import Blueprint, request, jsonify, session
from db import get_db_connection
from utils.security import hash_password, check_password
from mysql.connector import Error

auth_bp = Blueprint('auth', __name__)

@auth_bp.route('/family/register', methods=['POST'])
def register_family():
    """
    Register a family account.
    Validates duplicate email and inserts family record with bcrypt hashed password.
    """
    data = request.get_json() or {}
    family_name = data.get('family_name', '').strip()
    email = data.get('email', '').strip().lower()
    contact_no = data.get('contact_no', '').strip()
    address = data.get('address', '').strip()
    password = data.get('password', '')

    if not all([family_name, email, contact_no, address, password]):
        return jsonify({"error": "All fields are required"}), 400

    conn = None
    try:
        conn = get_db_connection()
        cursor = conn.cursor(dictionary=True)

        # Check for duplicate email (Primary / Unique key constraint check)
        check_query = "SELECT family_id FROM families WHERE email = %s"
        cursor.execute(check_query, (email,))
        if cursor.fetchone():
            return jsonify({"error": "A family with this email address already exists"}), 409

        # Hash password securely with bcrypt
        pwd_hash = hash_password(password)

        insert_query = """
            INSERT INTO families (family_name, email, contact_no, address, password_hash)
            VALUES (%s, %s, %s, %s, %s)
        """
        cursor.execute(insert_query, (family_name, email, contact_no, address, pwd_hash))
        conn.commit()

        new_family_id = cursor.lastrowid
        cursor.close()

        # Set session
        session['user_type'] = 'family'
        session['family_id'] = new_family_id
        session['family_name'] = family_name
        session['email'] = email

        return jsonify({
            "message": "Family registered successfully",
            "family": {
                "family_id": new_family_id,
                "family_name": family_name,
                "email": email,
                "contact_no": contact_no,
                "address": address
            }
        }), 201

    except Error as e:
        if conn:
            conn.rollback()
        return jsonify({"error": f"Database error: {str(e)}"}), 500
    finally:
        if conn and conn.is_connected():
            conn.close()

@auth_bp.route('/family/login', methods=['POST'])
def login_family():
    """
    Family login endpoint.
    Retrieves family by email and validates bcrypt password.
    """
    data = request.get_json() or {}
    email = data.get('email', '').strip().lower()
    password = data.get('password', '')

    if not email or not password:
        return jsonify({"error": "Email and password are required"}), 400

    conn = None
    try:
        conn = get_db_connection()
        cursor = conn.cursor(dictionary=True)

        query = "SELECT family_id, family_name, email, contact_no, address, password_hash FROM families WHERE email = %s"
        cursor.execute(query, (email,))
        family = cursor.fetchone()
        cursor.close()

        if not family or not check_password(password, family['password_hash']):
            return jsonify({"error": "Invalid email or password"}), 401

        session['user_type'] = 'family'
        session['family_id'] = family['family_id']
        session['family_name'] = family['family_name']
        session['email'] = family['email']
        session.pop('member_id', None)
        session.pop('member_name', None)

        return jsonify({
            "message": "Login successful",
            "user_type": "family",
            "family": {
                "family_id": family['family_id'],
                "family_name": family['family_name'],
                "email": family['email'],
                "contact_no": family['contact_no'],
                "address": family['address']
            }
        }), 200

    except Error as e:
        return jsonify({"error": f"Database error: {str(e)}"}), 500
    finally:
        if conn and conn.is_connected():
            conn.close()

@auth_bp.route('/member/login', methods=['POST'])
def login_member():
    """
    Individual Member login endpoint.
    Performs INNER JOIN with families to load full context for session.
    """
    data = request.get_json() or {}
    email = data.get('email', '').strip().lower()
    password = data.get('password', '')

    if not email or not password:
        return jsonify({"error": "Email and password are required"}), 400

    conn = None
    try:
        conn = get_db_connection()
        cursor = conn.cursor(dictionary=True)

        # INNER JOIN members and families
        query = """
            SELECT m.member_id, m.family_id, m.member_name, m.age, m.gender, m.email, m.password_hash,
                   f.family_name
            FROM members m
            INNER JOIN families f ON m.family_id = f.family_id
            WHERE m.email = %s
        """
        cursor.execute(query, (email,))
        member = cursor.fetchone()
        cursor.close()

        if not member or not check_password(password, member['password_hash']):
            return jsonify({"error": "Invalid member credentials"}), 401

        session['user_type'] = 'member'
        session['family_id'] = member['family_id']
        session['family_name'] = member['family_name']
        session['member_id'] = member['member_id']
        session['member_name'] = member['member_name']
        session['email'] = member['email']

        return jsonify({
            "message": "Member login successful",
            "user_type": "member",
            "member": {
                "member_id": member['member_id'],
                "family_id": member['family_id'],
                "family_name": member['family_name'],
                "member_name": member['member_name'],
                "age": member['age'],
                "gender": member['gender'],
                "email": member['email']
            }
        }), 200

    except Error as e:
        return jsonify({"error": f"Database error: {str(e)}"}), 500
    finally:
        if conn and conn.is_connected():
            conn.close()

@auth_bp.route('/current-user', methods=['GET'])
def get_current_user():
    """Returns currently authenticated session details."""
    if 'user_type' not in session:
        return jsonify({"authenticated": False}), 200

    return jsonify({
        "authenticated": True,
        "user_type": session.get('user_type'),
        "family_id": session.get('family_id'),
        "family_name": session.get('family_name'),
        "member_id": session.get('member_id'),
        "member_name": session.get('member_name'),
        "email": session.get('email')
    }), 200

@auth_bp.route('/logout', methods=['POST'])
def logout():
    """Clear session."""
    session.clear()
    return jsonify({"message": "Logged out successfully"}), 200

