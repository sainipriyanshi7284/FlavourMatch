import os
from flask import Flask, jsonify, send_from_directory
from flask_cors import CORS
from dotenv import load_dotenv
from db import init_db_pool, test_connection

# Import Blueprints
from routes.auth import auth_bp
from routes.members import members_bp
from routes.foods import foods_bp
from routes.preferences import preferences_bp
from routes.meals import meals_bp
from routes.recommendations import recommendations_bp
from routes.analytics import analytics_bp

# Load environment configuration
load_dotenv()

# Determine frontend static folder
FRONTEND_DIR = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', 'frontend'))

app = Flask(__name__, static_folder=FRONTEND_DIR, static_url_path='')
app.secret_key = os.getenv("SECRET_KEY", "flavormatch_super_secret_key_2026")
app.config['SESSION_COOKIE_SAMESITE'] = 'Lax'
app.config['SESSION_COOKIE_HTTPONLY'] = True

# Enable CORS for frontend requests
CORS(app, supports_credentials=True)

# Register route blueprints
app.register_blueprint(auth_bp, url_prefix='/api/auth')
app.register_blueprint(members_bp, url_prefix='/api/members')
app.register_blueprint(foods_bp, url_prefix='/api/foods')
app.register_blueprint(preferences_bp, url_prefix='/api/preferences')
app.register_blueprint(meals_bp, url_prefix='/api/meals')
app.register_blueprint(recommendations_bp, url_prefix='/api/recommendations')
app.register_blueprint(analytics_bp, url_prefix='/api/analytics')

# Serve Frontend Pages
@app.route('/')
def serve_index():
    return send_from_directory(FRONTEND_DIR, 'index.html')

@app.route('/dashboard')
@app.route('/dashboard.html')
def serve_dashboard():
    return send_from_directory(FRONTEND_DIR, 'dashboard.html')

@app.route('/api/health')
def health_check():
    """Diagnostic endpoint to inspect MySQL connectivity."""
    status, msg = test_connection()
    return jsonify({
        "status": "healthy" if status else "db_disconnected",
        "mysql_connected": status,
        "message": msg
    }), (200 if status else 503)

if __name__ == '__main__':
    # Initialize connection pool without modifying or auto-creating tables
    init_db_pool()
    port = int(os.getenv("PORT", 5000))
    print(f" * FlavorMatch DBMS Backend starting on http://localhost:{port}")
    app.run(host='0.0.0.0', port=port, debug=True)

