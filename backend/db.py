import os
import mysql.connector
from mysql.connector import Error, pooling
from dotenv import load_dotenv

# Load environment variables
load_dotenv()

DB_HOST = os.getenv("DB_HOST", "localhost")
DB_USER = os.getenv("DB_USER", "root")
DB_PASSWORD = os.getenv("DB_PASSWORD", "root")
DB_PORT = int(os.getenv("DB_PORT", "3306"))
DB_NAME = os.getenv("DB_NAME", "FlavorMatch")

# Connection pool setup
db_pool = None

def init_db_pool():
    global db_pool
    try:
        db_pool = pooling.MySQLConnectionPool(
            pool_name="flavormatch_pool",
            pool_size=5,
            pool_reset_session=True,
            host=DB_HOST,
            user=DB_USER,
            password=DB_PASSWORD,
            port=DB_PORT,
            database=DB_NAME
        )
        print(f"[DBMS] Connection pool initialized for database: {DB_NAME}")
    except Error as e:
        print(f"[DBMS ERROR] Failed to connect to MySQL pool: {e}")
        db_pool = None

def get_db_connection():
    """
    Returns a pooled connection if available, otherwise creates a direct connection.
    Does NOT automatically create or modify database tables.
    """
    global db_pool
    if db_pool:
        try:
            return db_pool.get_connection()
        except Error:
            pass
            
    # Direct connection fallback
    return mysql.connector.connect(
        host=DB_HOST,
        user=DB_USER,
        password=DB_PASSWORD,
        port=DB_PORT,
        database=DB_NAME
    )

def test_connection():
    """Test helper to check if MySQL instance is running and reachable."""
    try:
        conn = get_db_connection()
        if conn.is_connected():
            cursor = conn.cursor()
            cursor.execute("SELECT DATABASE();")
            db_curr = cursor.fetchone()
            cursor.close()
            conn.close()
            return True, f"Connected to {db_curr[0]}"
    except Error as e:
        return False, str(e)
    return False, "Unknown connection error"

