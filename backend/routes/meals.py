from flask import Blueprint, request, jsonify, session
from db import get_db_connection
from mysql.connector import Error
from datetime import date

meals_bp = Blueprint('meals', __name__)

@meals_bp.route('/log', methods=['POST'])
def log_meal():
    """
    Log a meal session with multiple food items.
    CRITICAL DBMS REQUIREMENT: Uses Database Transactions (commit / rollback).
    Inserts into meal_logs (parent) and meal_log_items (child).
    """
    data = request.get_json() or {}
    member_id = data.get('member_id') or session.get('member_id')
    meal_type = data.get('meal_type')  # Breakfast, Lunch, Dinner, Snacks
    meal_date = data.get('meal_date') or str(date.today())
    items = data.get('items', [])  # list of {"food_id": 1, "quantity": "1 Bowl"}

    if not member_id:
        return jsonify({"error": "Member must be selected or logged in"}), 400

    if not meal_type or meal_type not in ['Breakfast', 'Lunch', 'Dinner', 'Snacks']:
        return jsonify({"error": "Valid meal_type (Breakfast, Lunch, Dinner, Snacks) is required"}), 400

    if not items or not isinstance(items, list):
        return jsonify({"error": "At least one food item must be selected"}), 400

    conn = None
    try:
        conn = get_db_connection()
        # Explicitly begin transaction
        conn.start_transaction()
        cursor = conn.cursor(dictionary=True)

        # 1. Insert into meal_logs
        insert_log_query = """
            INSERT INTO meal_logs (member_id, meal_date, meal_type)
            VALUES (%s, %s, %s)
        """
        cursor.execute(insert_log_query, (member_id, meal_date, meal_type))
        log_id = cursor.lastrowid

        # 2. Insert into meal_log_items for each chosen food
        insert_item_query = """
            INSERT INTO meal_log_items (log_id, food_id, quantity)
            VALUES (%s, %s, %s)
        """
        for item in items:
            food_id = item.get('food_id')
            quantity = item.get('quantity', '1 Serving').strip()
            if not food_id:
                continue
            cursor.execute(insert_item_query, (log_id, food_id, quantity))

        # Commit the transaction atomicity
        conn.commit()
        cursor.close()

        return jsonify({
            "message": "Meal logged successfully with all items!",
            "log_id": log_id,
            "meal_date": meal_date,
            "meal_type": meal_type,
            "items_count": len(items)
        }), 201

    except Error as e:
        if conn:
            # Transaction rollback on failure
            conn.rollback()
        return jsonify({"error": f"Database transaction failed: {str(e)}"}), 500
    finally:
        if conn and conn.is_connected():
            conn.close()

@meals_bp.route('/history', methods=['GET'])
def get_meal_history():
    """
    Get detailed meal history.
    Retrieves information using SQL JOINs across meal_logs, meal_log_items, foods, and members.
    Supports filtering by member_id or family_id.
    """
    member_id = request.args.get('member_id') or session.get('member_id')
    family_id = request.args.get('family_id') or session.get('family_id')

    if not member_id and not family_id:
        return jsonify({"error": "Authentication or family_id/member_id required"}), 401

    conn = None
    try:
        conn = get_db_connection()
        cursor = conn.cursor(dictionary=True)

        params = []
        where_clauses = []

        if member_id:
            where_clauses.append("ml.member_id = %s")
            params.append(member_id)
        elif family_id:
            where_clauses.append("m.family_id = %s")
            params.append(family_id)

        where_sql = " AND ".join(where_clauses)

        # Multi-table JOIN demonstrating DBMS concepts
        query = f"""
            SELECT 
                ml.log_id,
                ml.meal_date,
                ml.meal_type,
                m.member_id,
                m.member_name,
                GROUP_CONCAT(CONCAT(f.food_name, ' (', mli.quantity, ')') ORDER BY f.food_name SEPARATOR ', ') AS food_summary,
                GROUP_CONCAT(f.food_name ORDER BY f.food_name SEPARATOR ' + ') AS foods_display,
                GROUP_CONCAT(mli.quantity ORDER BY f.food_name SEPARATOR ', ') AS quantities_display,
                SUM(f.calories) AS total_calories
            FROM meal_logs ml
            INNER JOIN members m ON ml.member_id = m.member_id
            INNER JOIN meal_log_items mli ON ml.log_id = mli.log_id
            INNER JOIN foods f ON mli.food_id = f.food_id
            WHERE {where_sql}
            GROUP BY ml.log_id, ml.meal_date, ml.meal_type, m.member_id, m.member_name
            ORDER BY ml.meal_date DESC, ml.log_id DESC
        """
        cursor.execute(query, params)
        history = cursor.fetchall()
        cursor.close()

        # Format dates as strings for JSON
        for row in history:
            if hasattr(row['meal_date'], 'isoformat'):
                row['meal_date'] = row['meal_date'].isoformat()

        return jsonify({"history": history}), 200

    except Error as e:
        return jsonify({"error": f"Database error: {str(e)}"}), 500
    finally:
        if conn and conn.is_connected():
            conn.close()

