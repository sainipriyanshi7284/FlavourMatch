-- ==============================================================================
-- FlavorMatch Sample Data & Initial Seeds
-- Realistic test data for family, members, rich food catalogue, and preferences
-- ==============================================================================

USE FlavorMatch;

-- ------------------------------------------------------------------------------
-- 1. Insert Sample Foods
-- High quality mix of Indian, Healthy, and popular dishes matching the screenshots
-- ------------------------------------------------------------------------------
INSERT INTO foods (food_name, cuisine_type, calories, health_category, description) VALUES
('Paneer Butter Masala', 'Indian', 320, 'Moderate', 'Rich, creamy cottage cheese in a spiced tomato gravy.'),
('Vegetable Biryani', 'Indian', 280, 'Moderate', 'Fragrant basmati rice layered with vegetables and aromatic spices.'),
('Dal Makhani', 'Indian', 350, 'Moderate', 'Slow-cooked whole black lentils with butter and cream.'),
('Grilled Salad', 'Continental', 120, 'Healthy', 'Fresh garden veggies lightly tossed with olive oil and herbs.'),
('Vegetable Khichdi', 'Indian', 250, 'Healthy', 'Comforting wholesome mix of yellow lentils and rice with cumin.'),
('Quinoa Salad', 'Continental', 220, 'Healthy', 'High-protein quinoa with diced cucumbers, tomatoes and lemon dressing.'),
('Moong Dal Chilla', 'Indian', 200, 'Healthy', 'Nutritious savory yellow lentil pancakes packed with herbs.'),
('Oats with Fruits & Nuts', 'Healthy Breakfast', 210, 'Healthy', 'Warm rolled oats cooked with milk, sliced bananas, berries and almonds.'),
('Paneer Tikka', 'Indian', 260, 'Healthy', 'Marinated cubes of cottage cheese char-grilled with bell peppers.'),
('Fruit Bowl', 'Healthy Breakfast', 110, 'Healthy', 'Seasonal assortment of fresh papaya, apples, pomegranate and watermelon.'),
('Palak Paneer', 'Indian', 240, 'Healthy', 'Cottage cheese cubes simmered in a smooth, nutrient-dense spinach gravy.'),
('Mixed Vegetable Curry', 'Indian', 210, 'Healthy', 'Assorted seasonal vegetables stewed in a mildly spiced onion-tomato curry.'),
('Dal Tadka with Jeera Rice', 'Indian', 260, 'Moderate', 'Yellow lentils tempered with ghee, garlic, and cumin, served with rice.'),
('Chole Bhature', 'Indian', 550, 'Junk', 'Spicy chickpeas served with deep-fried leavened sourdough bread.'),
('Crispy French Fries', 'Fast Food', 365, 'Junk', 'Golden deep-fried salted potato strips.'),
('Cheese Pizza Slice', 'Italian', 290, 'Junk', 'Oven-baked flatbread topped with tomato sauce and mozzarella cheese.'),
('Veg Burger with Mayo', 'Fast Food', 420, 'Junk', 'Crispy spiced vegetable patty sandwiched in a bun with mayo.'),
('Idli with Sambar & Chutney', 'South Indian', 180, 'Healthy', 'Steamed fermented rice and lentil cakes served with lentil soup.');

-- ------------------------------------------------------------------------------
-- 2. Insert Sample Family: "Sharma Family"
-- Note: Passwords stored as Bcrypt hashes (Default password for all sample accounts is: 'password123')
-- Hash for 'password123' using bcrypt:
-- $2b$12$eX8m6Ufq66P37l7g1o1gUeM8QzQjE7M1lK47wWv41w0uK6YlDk4tq (or we generate standard verification)
-- ------------------------------------------------------------------------------
INSERT INTO families (family_name, email, contact_no, address, password_hash) VALUES
('Sharma Family', 'sharma@flavormatch.com', '+91 9876543210', '142 Gulmohar Lane, Mumbai, Maharashtra', '$2b$12$hayLSy9cgDT.E7.oFmxygusxct8hSMP7vVUdagaXC8f0o5dNiLKdG');

-- ------------------------------------------------------------------------------
-- 3. Insert Members under Sharma Family
-- Let Sharma family_id be 1 (retrieved dynamically via subquery)
-- ------------------------------------------------------------------------------
INSERT INTO members (family_id, member_name, age, gender, email, password_hash)
SELECT family_id, 'Rajesh Sharma', 45, 'Male', 'rajesh@flavormatch.com', '$2b$12$hayLSy9cgDT.E7.oFmxygusxct8hSMP7vVUdagaXC8f0o5dNiLKdG'
FROM families WHERE email = 'sharma@flavormatch.com';

INSERT INTO members (family_id, member_name, age, gender, email, password_hash)
SELECT family_id, 'Priya Sharma', 42, 'Female', 'priya@flavormatch.com', '$2b$12$hayLSy9cgDT.E7.oFmxygusxct8hSMP7vVUdagaXC8f0o5dNiLKdG'
FROM families WHERE email = 'sharma@flavormatch.com';

INSERT INTO members (family_id, member_name, age, gender, email, password_hash)
SELECT family_id, 'Aarav Sharma', 16, 'Male', 'aarav@flavormatch.com', '$2b$12$hayLSy9cgDT.E7.oFmxygusxct8hSMP7vVUdagaXC8f0o5dNiLKdG'
FROM families WHERE email = 'sharma@flavormatch.com';

-- ------------------------------------------------------------------------------
-- 4. Insert Preferences for Members
-- ------------------------------------------------------------------------------
-- Rajesh Sharma Likes: Dal Makhani, Paneer Tikka, Moong Dal Chilla; Dislikes: Cheese Pizza Slice
INSERT INTO member_preferences (member_id, food_id, preference_type)
SELECT m.member_id, f.food_id, 'Like'
FROM members m, foods f 
WHERE m.email = 'rajesh@flavormatch.com' AND f.food_name IN ('Dal Makhani', 'Paneer Tikka', 'Moong Dal Chilla');

INSERT INTO member_preferences (member_id, food_id, preference_type)
SELECT m.member_id, f.food_id, 'Dislike'
FROM members m, foods f 
WHERE m.email = 'rajesh@flavormatch.com' AND f.food_name IN ('Cheese Pizza Slice');

-- Priya Sharma Likes: Vegetable Khichdi, Quinoa Salad, Mixed Vegetable Curry; Dislikes: Crispy French Fries
INSERT INTO member_preferences (member_id, food_id, preference_type)
SELECT m.member_id, f.food_id, 'Like'
FROM members m, foods f 
WHERE m.email = 'priya@flavormatch.com' AND f.food_name IN ('Vegetable Khichdi', 'Quinoa Salad', 'Mixed Vegetable Curry');

INSERT INTO member_preferences (member_id, food_id, preference_type)
SELECT m.member_id, f.food_id, 'Dislike'
FROM members m, foods f 
WHERE m.email = 'priya@flavormatch.com' AND f.food_name IN ('Crispy French Fries');

-- Aarav Sharma Likes: Vegetable Biryani, Paneer Butter Masala, Fruit Bowl; Dislikes: Dal Tadka with Jeera Rice
INSERT INTO member_preferences (member_id, food_id, preference_type)
SELECT m.member_id, f.food_id, 'Like'
FROM members m, foods f 
WHERE m.email = 'aarav@flavormatch.com' AND f.food_name IN ('Vegetable Biryani', 'Paneer Butter Masala', 'Fruit Bowl');

INSERT INTO member_preferences (member_id, food_id, preference_type)
SELECT m.member_id, f.food_id, 'Dislike'
FROM members m, foods f 
WHERE m.email = 'aarav@flavormatch.com' AND f.food_name IN ('Dal Tadka with Jeera Rice');

-- ------------------------------------------------------------------------------
-- 5. Insert Sample Historical Meal Logs and Log Items (Multi-table transaction)
-- ------------------------------------------------------------------------------
-- Rajesh logged Breakfast 4 days ago: Oats with Fruits & Nuts
INSERT INTO meal_logs (member_id, meal_date, meal_type)
SELECT member_id, DATE_SUB(CURDATE(), INTERVAL 4 DAY), 'Breakfast'
FROM members WHERE email = 'rajesh@flavormatch.com';

SET @last_log_id = LAST_INSERT_ID();
INSERT INTO meal_log_items (log_id, food_id, quantity)
SELECT @last_log_id, food_id, '1 Bowl'
FROM foods WHERE food_name = 'Oats with Fruits & Nuts';

-- Rajesh logged Lunch 4 days ago: Vegetable Biryani
INSERT INTO meal_logs (member_id, meal_date, meal_type)
SELECT member_id, DATE_SUB(CURDATE(), INTERVAL 4 DAY), 'Lunch'
FROM members WHERE email = 'rajesh@flavormatch.com';

SET @last_log_id = LAST_INSERT_ID();
INSERT INTO meal_log_items (log_id, food_id, quantity)
SELECT @last_log_id, food_id, '1 Plate'
FROM foods WHERE food_name = 'Vegetable Biryani';

-- Rajesh logged Dinner yesterday: Paneer Butter Masala
INSERT INTO meal_logs (member_id, meal_date, meal_type)
SELECT member_id, DATE_SUB(CURDATE(), INTERVAL 1 DAY), 'Dinner'
FROM members WHERE email = 'rajesh@flavormatch.com';

SET @last_log_id = LAST_INSERT_ID();
INSERT INTO meal_log_items (log_id, food_id, quantity)
SELECT @last_log_id, food_id, '1 Plate'
FROM foods WHERE food_name = 'Paneer Butter Masala';

-- Priya logged Breakfast today: Oats with Fruits & Nuts + Fruit Bowl (Multiple items per session)
INSERT INTO meal_logs (member_id, meal_date, meal_type)
SELECT member_id, CURDATE(), 'Breakfast'
FROM members WHERE email = 'priya@flavormatch.com';

SET @last_log_id = LAST_INSERT_ID();
INSERT INTO meal_log_items (log_id, food_id, quantity)
SELECT @last_log_id, food_id, '1 Bowl'
FROM foods WHERE food_name = 'Oats with Fruits & Nuts';

INSERT INTO meal_log_items (log_id, food_id, quantity)
SELECT @last_log_id, food_id, '1 Plate'
FROM foods WHERE food_name = 'Fruit Bowl';

