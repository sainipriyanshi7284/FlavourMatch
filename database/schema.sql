CREATE DATABASE IF NOT EXISTS FlavorMatch;
USE FlavorMatch;

CREATE TABLE IF NOT EXISTS families (
    family_id INT AUTO_INCREMENT PRIMARY KEY,
    family_name VARCHAR(100) NOT NULL,
    email VARCHAR(150) NOT NULL UNIQUE,
    contact_no VARCHAR(20) NOT NULL,
    address TEXT NOT NULL,
    password VARCHAR(255) NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS members (
    member_id INT AUTO_INCREMENT PRIMARY KEY,
    family_id INT NOT NULL,
    member_name VARCHAR(100) NOT NULL,
    age INT NOT NULL,
    gender ENUM('Male', 'Female', 'Other') NOT NULL,
    email VARCHAR(150) NOT NULL UNIQUE,
    password VARCHAR(255) NOT NULL,
    FOREIGN KEY (family_id) REFERENCES families(family_id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS foods (
    food_id INT AUTO_INCREMENT PRIMARY KEY,
    food_name VARCHAR(120) NOT NULL UNIQUE,
    cuisine_type VARCHAR(60) NOT NULL,
    calories INT NOT NULL,
    health_category ENUM('Healthy', 'Moderate', 'Junk') NOT NULL,
    description TEXT
);

CREATE TABLE IF NOT EXISTS member_preferences (
    preference_id INT AUTO_INCREMENT PRIMARY KEY,
    member_id INT NOT NULL,
    food_id INT NOT NULL,
    preference_type ENUM('Like', 'Dislike') NOT NULL,
    FOREIGN KEY (member_id) REFERENCES members(member_id) ON DELETE CASCADE,
    FOREIGN KEY (food_id) REFERENCES foods(food_id) ON DELETE CASCADE,
    UNIQUE (member_id, food_id)
);

CREATE TABLE IF NOT EXISTS meal_logs (
    log_id INT AUTO_INCREMENT PRIMARY KEY,
    member_id INT NOT NULL,
    meal_date DATE NOT NULL,
    meal_type ENUM('Breakfast', 'Lunch', 'Dinner', 'Snacks') NOT NULL,
    FOREIGN KEY (member_id) REFERENCES members(member_id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS meal_log_items (
    item_id INT AUTO_INCREMENT PRIMARY KEY,
    log_id INT NOT NULL,
    food_id INT NOT NULL,
    quantity VARCHAR(50) NOT NULL,
    FOREIGN KEY (log_id) REFERENCES meal_logs(log_id) ON DELETE CASCADE,
    FOREIGN KEY (food_id) REFERENCES foods(food_id)
);

CREATE INDEX idx_members_family ON members(family_id);
CREATE INDEX idx_pref_member ON member_preferences(member_id);
CREATE INDEX idx_meal_logs_member_date ON meal_logs(member_id, meal_date);
CREATE INDEX idx_foods_cuisine ON foods(cuisine_type);
CREATE INDEX idx_foods_health ON foods(health_category);
