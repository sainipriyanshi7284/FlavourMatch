-- ==============================================================================
-- FlavorMatch Database Schema
-- Database: FlavorMatch
-- Description: Core 6 tables with primary keys, foreign keys, and constraints
-- ==============================================================================

CREATE DATABASE IF NOT EXISTS FlavorMatch;
USE FlavorMatch;

-- 1. families Table
-- Stores registered family accounts with secure credentials
CREATE TABLE IF NOT EXISTS families (
    family_id INT AUTO_INCREMENT PRIMARY KEY,
    family_name VARCHAR(100) NOT NULL,
    email VARCHAR(150) NOT NULL UNIQUE,
    contact_no VARCHAR(20) NOT NULL,
    address TEXT NOT NULL,
    password_hash VARCHAR(255) NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;

-- 2. members Table
-- Stores individual members belonging to a family (One-to-Many: Family -> Members)
CREATE TABLE IF NOT EXISTS members (
    member_id INT AUTO_INCREMENT PRIMARY KEY,
    family_id INT NOT NULL,
    member_name VARCHAR(100) NOT NULL,
    age INT NOT NULL,
    gender ENUM('Male', 'Female', 'Other') NOT NULL,
    email VARCHAR(150) NOT NULL UNIQUE,
    password_hash VARCHAR(255) NOT NULL,
    CONSTRAINT fk_members_family
        FOREIGN KEY (family_id) REFERENCES families(family_id)
        ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB;

-- 3. foods Table
-- Master catalogue of foods with nutrition and health category
CREATE TABLE IF NOT EXISTS foods (
    food_id INT AUTO_INCREMENT PRIMARY KEY,
    food_name VARCHAR(120) NOT NULL,
    cuisine_type VARCHAR(60) NOT NULL,
    calories INT NOT NULL,
    health_category ENUM('Healthy', 'Moderate', 'Junk') NOT NULL,
    description TEXT
) ENGINE=InnoDB;

-- 4. member_preferences Table
-- Stores individual food preferences (Like / Dislike)
-- Demonstrates Many-to-Many relationship between Members and Foods
CREATE TABLE IF NOT EXISTS member_preferences (
    preference_id INT AUTO_INCREMENT PRIMARY KEY,
    member_id INT NOT NULL,
    food_id INT NOT NULL,
    preference_type ENUM('Like', 'Dislike') NOT NULL,
    CONSTRAINT fk_pref_member
        FOREIGN KEY (member_id) REFERENCES members(member_id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_pref_food
        FOREIGN KEY (food_id) REFERENCES foods(food_id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT uq_member_food_pref UNIQUE (member_id, food_id)
) ENGINE=InnoDB;

-- 5. meal_logs Table
-- Parent table for meal logging sessions
CREATE TABLE IF NOT EXISTS meal_logs (
    log_id INT AUTO_INCREMENT PRIMARY KEY,
    member_id INT NOT NULL,
    meal_date DATE NOT NULL,
    meal_type ENUM('Breakfast', 'Lunch', 'Dinner', 'Snacks') NOT NULL,
    CONSTRAINT fk_meal_member
        FOREIGN KEY (member_id) REFERENCES members(member_id)
        ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB;

-- 6. meal_log_items Table
-- Child table holding multi-item lines for each meal session (One-to-Many: meal_logs -> meal_log_items)
CREATE TABLE IF NOT EXISTS meal_log_items (
    item_id INT AUTO_INCREMENT PRIMARY KEY,
    log_id INT NOT NULL,
    food_id INT NOT NULL,
    quantity VARCHAR(50) NOT NULL,
    CONSTRAINT fk_item_log
        FOREIGN KEY (log_id) REFERENCES meal_logs(log_id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_item_food
        FOREIGN KEY (food_id) REFERENCES foods(food_id)
        ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB;

-- Indexes for performance optimization on frequent foreign key and search lookups
CREATE INDEX idx_members_family ON members(family_id);
CREATE INDEX idx_pref_member ON member_preferences(member_id);
CREATE INDEX idx_meal_logs_member_date ON meal_logs(member_id, meal_date);
CREATE INDEX idx_meal_log_items_food ON meal_log_items(food_id);
CREATE INDEX idx_foods_cuisine ON foods(cuisine_type);
CREATE INDEX idx_foods_health ON foods(health_category);

