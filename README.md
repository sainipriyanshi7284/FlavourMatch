# FlavorMatch — Family Food Recommendation System

> **DBMS Academic Project**  
> **Tagline:** *"Your family's next favourite meal starts here."*  
> **Core Purpose:** Solves the everyday household question: *"Aaj khane mein kya banaye?"*

---

## 🥗 Project Architecture & Technology Stack

- **Frontend:** HTML5, CSS3, JavaScript (Fetch API, responsive modern food UI)
- **Backend:** Python 3, Flask, Flask-CORS, Bcrypt (Password Hashing), Python-dotenv
- **Database:** MySQL 8.0+
- **Driver:** `mysql-connector-python` (Direct parameterized SQL queries, **No ORMs**, **No SQLAlchemy**)

---

## 📁 Repository Structure

```
FlavorMatch/
│
├── database/
│   ├── schema.sql                 # Core 6 tables with PK, FK, and CASCADE constraints
│   ├── advanced_features.sql      # Stored procedures (GetRecommendations, GetFamilyRecommendations), Views & Triggers
│   ├── sample_data.sql            # Seeds for families, members, foods, preferences, and meal history
│   └── queries.sql                # Complete DBMS showcase queries (JOINs, Aggregates, GROUP BY, Subqueries)
│
├── backend/
│   ├── app.py                     # Flask application entry point and blueprint registrations
│   ├── db.py                      # MySQL connection pool using mysql-connector-python
│   ├── requirements.txt           # Python dependencies
│   ├── .env                       # Environment & MySQL credentials configuration
│   ├── routes/
│   │   ├── auth.py                # Family & Member authentication with bcrypt
│   │   ├── members.py             # One-to-Many Member management under families
│   │   ├── foods.py               # Food catalogue and filtering
│   │   ├── preferences.py         # Member preferences (Like/Dislike - Many-to-Many)
│   │   ├── meals.py               # Multi-item meal logging with ACID Transactions & History
│   │   ├── recommendations.py     # Stored procedure execution for individual & family recs
│   │   └── analytics.py           # SQL aggregate calculations (GROUP BY, HAVING)
│   └── utils/
│       └── security.py            # Bcrypt hashing & verification
│
├── frontend/
│   ├── index.html                 # Landing page & modal auth (Family/Member login & signup)
│   ├── dashboard.html             # Main application dashboard (All 8 views integrated)
│   ├── styles.css                 # Custom warm cream / sage green / olive palette stylesheet
│   └── script.js                  # Frontend controller & MySQL API connector
│
└── README.md
```

---

## 🗄️ Database Setup Instructions (Manual MySQL Workbench Execution)

As per DBMS project requirements, tables and routines are **not auto-created by code**. Follow these simple steps in **MySQL Workbench**:

1. Open **MySQL Workbench** and connect to your local MySQL server.
2. Open and execute [`database/schema.sql`](file:///c:/Users/hp/FlavourMatch/database/schema.sql):
   - Creates database `FlavorMatch`.
   - Creates the 6 core tables: `families`, `members`, `foods`, `member_preferences`, `meal_logs`, `meal_log_items`.
   - Adds necessary performance indexes.
3. Open and execute [`database/advanced_features.sql`](file:///c:/Users/hp/FlavourMatch/database/advanced_features.sql):
   - Creates `GetRecommendations` and `GetFamilyRecommendations` stored procedures.
   - Creates views (`view_detailed_meal_history`, `view_member_preference_summary`).
   - Sets up data validation triggers.
4. Open and execute [`database/sample_data.sql`](file:///c:/Users/hp/FlavourMatch/database/sample_data.sql):
   - Seeds sample family (**Sharma Family** - `sharma@flavormatch.com` / `password123`).
   - Seeds members: **Rajesh Sharma**, **Priya Sharma**, **Aarav Sharma**.
   - Seeds 18 diverse food dishes, historical preferences, and past meal logs.

---

## ⚙️ Backend Configuration & Running

1. **Configure MySQL Credentials**:
   Open [`backend/.env`](file:///c:/Users/hp/FlavourMatch/backend/.env) and update your MySQL password and user:
   ```env
   DB_HOST=localhost
   DB_USER=root
   DB_PASSWORD=your_mysql_password
   DB_PORT=3306
   DB_NAME=FlavorMatch
   SECRET_KEY=flavormatch_super_secret_key_2026
   ```

2. **Run the Flask Backend**:
   Because your computer has both Python 2.7 (default `python` in PATH) and Python 3.12 installed, you should run the app with Python 3:

   **Option A: Double click the launcher script**
   - Double-click [`run_flavormatch.bat`](file:///c:/Users/hp/FlavourMatch/run_flavormatch.bat) in the project root directory.

   **Option B: From PowerShell / Command Prompt**
   ```powershell
   cd backend
   & "C:\Users\hp\AppData\Local\Programs\Python\Python312\python.exe" app.py
   ```
   Or if `python3` is available in your shell:
   ```bash
   cd backend
   python3 app.py
   ```
   The backend will start at: `http://localhost:5000`

3. **Open the Web Application**:
   Navigate to:
   - Landing Page: `http://localhost:5000/`
   - Dashboard: `http://localhost:5000/dashboard.html`

---

## 🎓 DBMS Academic Concepts Demonstrated

1. **Primary & Foreign Keys**: All tables enforce referential integrity with `ON DELETE CASCADE` and `ON UPDATE CASCADE`.
2. **Normalization (1NF, 2NF, 3NF)**: Clean relations separating family credentials, member profiles, foods, preferences, and multi-item meal receipts.
3. **Relationships**:
   - **One-to-Many**: `families` → `members`, `meal_logs` → `meal_log_items`.
   - **Many-to-Many**: `members` ↔ `foods` resolved through the associative bridge table `member_preferences`.
4. **Multi-Table JOINs**:
   - `INNER JOIN` in authentication and meal history.
   - `LEFT JOIN` in food catalogue to display member-specific preference state.
5. **ACID Transactions**: Meal logging begins a transaction inserting into `meal_logs` and multiple child items into `meal_log_items`, followed by `COMMIT` or `ROLLBACK`.
6. **Stored Procedures**:
   - `GetRecommendations(p_member_id, p_healthy_only)`
   - `GetFamilyRecommendations(p_family_id, p_healthy_only)`
7. **Nested & Correlated Subqueries with `NOT EXISTS`**:
   - Excludes foods eaten in the past 3 days (`CURDATE() - INTERVAL 3 DAY`).
   - Excludes foods disliked by any family member.
8. **Aggregates & Grouping**:
   - Real-time calculations with `COUNT`, `SUM`, `AVG`, `ROUND`.
   - `GROUP BY` and `HAVING COUNT(mli.item_id) > 0` for most frequently consumed meals and dietary category percentages.
