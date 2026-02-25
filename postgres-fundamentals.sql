-- ============================================
-- PostgreSQL Fundamentals Reference
-- ============================================

-- ============================================
-- 1. TABLES - Creating and Managing Tables
-- ============================================

-- Basic table creation
CREATE TABLE users (
    user_id SERIAL PRIMARY KEY,
    username VARCHAR(50) NOT NULL UNIQUE,
    email VARCHAR(100) NOT NULL UNIQUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    is_active BOOLEAN DEFAULT true
);

CREATE TABLE products (
    product_id SERIAL PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    description TEXT,
    price NUMERIC(10, 2) NOT NULL,
    stock_quantity INTEGER DEFAULT 0,
    category VARCHAR(50),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE orders (
    order_id SERIAL PRIMARY KEY,
    user_id INTEGER NOT NULL,
    order_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    total_amount NUMERIC(10, 2),
    status VARCHAR(20) DEFAULT 'pending'
);

CREATE TABLE order_items (
    order_item_id SERIAL PRIMARY KEY,
    order_id INTEGER NOT NULL,
    product_id INTEGER NOT NULL,
    quantity INTEGER NOT NULL,
    price NUMERIC(10, 2) NOT NULL
);

-- ============================================
-- 2. DATATYPES - Common PostgreSQL Types
-- ============================================

CREATE TABLE datatype_examples (
    -- Numeric types
    id SERIAL,
    small_num SMALLINT,
    regular_num INTEGER,
    big_num BIGINT,
    decimal_num NUMERIC(10, 2),
    float_num REAL,
    double_num DOUBLE PRECISION,
    
    -- Character types
    fixed_char CHAR(10),
    var_char VARCHAR(100),
    unlimited_text TEXT,
    
    -- Date/Time types
    date_only DATE,
    time_only TIME,
    timestamp_val TIMESTAMP,
    timestamp_tz TIMESTAMPTZ,
    interval_val INTERVAL,
    
    -- Boolean
    is_active BOOLEAN,
    
    -- JSON
    json_data JSON,
    jsonb_data JSONB,
    
    -- Arrays
    tags TEXT[],
    numbers INTEGER[],
    
    -- UUID
    unique_id UUID DEFAULT gen_random_uuid(),
    
    -- Other types
    binary_data BYTEA,
    ip_address INET,
    mac_address MACADDR
);

-- ============================================
-- 3. CONSTRAINTS - Data Integrity Rules
-- ============================================

-- Add foreign key constraints
ALTER TABLE orders 
ADD CONSTRAINT fk_orders_user 
FOREIGN KEY (user_id) REFERENCES users(user_id) 
ON DELETE CASCADE;

ALTER TABLE order_items 
ADD CONSTRAINT fk_order_items_order 
FOREIGN KEY (order_id) REFERENCES orders(order_id) 
ON DELETE CASCADE;

ALTER TABLE order_items 
ADD CONSTRAINT fk_order_items_product 
FOREIGN KEY (product_id) REFERENCES products(product_id) 
ON DELETE RESTRICT;

-- Check constraints
ALTER TABLE products 
ADD CONSTRAINT chk_price_positive 
CHECK (price > 0);

ALTER TABLE products 
ADD CONSTRAINT chk_stock_non_negative 
CHECK (stock_quantity >= 0);

ALTER TABLE orders 
ADD CONSTRAINT chk_status_valid 
CHECK (status IN ('pending', 'processing', 'shipped', 'delivered', 'cancelled'));

-- Unique constraint
ALTER TABLE users 
ADD CONSTRAINT uq_email_lowercase 
UNIQUE (LOWER(email));

-- ============================================
-- 4. CRUD OPERATIONS
-- ============================================

-- CREATE (INSERT)
INSERT INTO users (username, email) 
VALUES ('john_doe', 'john@example.com');

INSERT INTO users (username, email) 
VALUES 
    ('jane_smith', 'jane@example.com'),
    ('bob_wilson', 'bob@example.com');

INSERT INTO products (name, description, price, stock_quantity, category) 
VALUES 
    ('Laptop', 'High-performance laptop', 999.99, 50, 'Electronics'),
    ('Mouse', 'Wireless mouse', 29.99, 200, 'Electronics'),
    ('Desk Chair', 'Ergonomic office chair', 299.99, 30, 'Furniture');

-- READ (SELECT)
SELECT * FROM users;

SELECT username, email FROM users WHERE is_active = true;

SELECT * FROM products WHERE price > 100 ORDER BY price DESC;

SELECT * FROM products WHERE category = 'Electronics' LIMIT 10;

-- UPDATE
UPDATE products 
SET price = 899.99, stock_quantity = stock_quantity - 1 
WHERE product_id = 1;

UPDATE users 
SET is_active = false 
WHERE created_at < CURRENT_TIMESTAMP - INTERVAL '1 year';

-- DELETE
DELETE FROM users WHERE user_id = 5;

DELETE FROM products WHERE stock_quantity = 0 AND created_at < CURRENT_TIMESTAMP - INTERVAL '6 months';

-- ============================================
-- 5. JOINS - Combining Data from Multiple Tables
-- ============================================

-- INNER JOIN - Only matching records
SELECT 
    o.order_id,
    u.username,
    o.order_date,
    o.total_amount
FROM orders o
INNER JOIN users u ON o.user_id = u.user_id;

-- LEFT JOIN - All records from left table
SELECT 
    u.username,
    COUNT(o.order_id) as order_count
FROM users u
LEFT JOIN orders o ON u.user_id = o.user_id
GROUP BY u.username;

-- Multiple joins
SELECT 
    o.order_id,
    u.username,
    p.name as product_name,
    oi.quantity,
    oi.price
FROM orders o
INNER JOIN users u ON o.user_id = u.user_id
INNER JOIN order_items oi ON o.order_id = oi.order_id
INNER JOIN products p ON oi.product_id = p.product_id;

-- RIGHT JOIN
SELECT 
    p.name,
    COALESCE(SUM(oi.quantity), 0) as total_sold
FROM order_items oi
RIGHT JOIN products p ON oi.product_id = p.product_id
GROUP BY p.name;

-- FULL OUTER JOIN
SELECT 
    u.username,
    o.order_id
FROM users u
FULL OUTER JOIN orders o ON u.user_id = o.user_id;

-- CROSS JOIN
SELECT 
    u.username,
    p.name
FROM users u
CROSS JOIN products p
LIMIT 10;

-- SELF JOIN
CREATE TABLE employees (
    employee_id SERIAL PRIMARY KEY,
    name VARCHAR(100),
    manager_id INTEGER
);

SELECT 
    e.name as employee,
    m.name as manager
FROM employees e
LEFT JOIN employees m ON e.manager_id = m.employee_id;

-- ============================================
-- 6. INDEXES - Performance Optimization
-- ============================================

-- B-tree index (default)
CREATE INDEX idx_users_email ON users(email);

CREATE INDEX idx_products_category ON products(category);

CREATE INDEX idx_orders_user_date ON orders(user_id, order_date);

-- Unique index
CREATE UNIQUE INDEX idx_users_username_unique ON users(LOWER(username));

-- Partial index
CREATE INDEX idx_active_users ON users(username) WHERE is_active = true;

-- Expression index
CREATE INDEX idx_users_email_lower ON users(LOWER(email));

-- GIN index for full-text search
CREATE INDEX idx_products_description_gin ON products USING GIN(to_tsvector('english', description));

-- Hash index
CREATE INDEX idx_products_id_hash ON products USING HASH(product_id);

-- View indexes
SELECT 
    schemaname,
    tablename,
    indexname,
    indexdef
FROM pg_indexes
WHERE tablename = 'users';

-- Drop index
DROP INDEX IF EXISTS idx_users_email;

-- ============================================
-- 7. VIEWS - Virtual Tables
-- ============================================

-- Simple view
CREATE VIEW active_users AS
SELECT user_id, username, email, created_at
FROM users
WHERE is_active = true;

-- Complex view with joins
CREATE VIEW order_summary AS
SELECT 
    o.order_id,
    u.username,
    u.email,
    o.order_date,
    o.status,
    COUNT(oi.order_item_id) as item_count,
    SUM(oi.quantity * oi.price) as total_amount
FROM orders o
INNER JOIN users u ON o.user_id = u.user_id
LEFT JOIN order_items oi ON o.order_id = oi.order_id
GROUP BY o.order_id, u.username, u.email, o.order_date, o.status;

-- Materialized view (cached results)
CREATE MATERIALIZED VIEW product_sales_stats AS
SELECT 
    p.product_id,
    p.name,
    p.category,
    COUNT(oi.order_item_id) as times_ordered,
    SUM(oi.quantity) as total_quantity_sold,
    SUM(oi.quantity * oi.price) as total_revenue
FROM products p
LEFT JOIN order_items oi ON p.product_id = oi.product_id
GROUP BY p.product_id, p.name, p.category;

-- Refresh materialized view
REFRESH MATERIALIZED VIEW product_sales_stats;

-- Use views
SELECT * FROM active_users;
SELECT * FROM order_summary WHERE status = 'delivered';

-- Updatable view
CREATE VIEW electronics_products AS
SELECT product_id, name, price, stock_quantity
FROM products
WHERE category = 'Electronics'
WITH CHECK OPTION;

-- Drop view
DROP VIEW IF EXISTS active_users;
DROP MATERIALIZED VIEW IF EXISTS product_sales_stats;

-- ============================================
-- 8. TRANSACTIONS - ACID Compliance
-- ============================================

-- Basic transaction
BEGIN;
    INSERT INTO users (username, email) VALUES ('test_user', 'test@example.com');
    UPDATE products SET stock_quantity = stock_quantity - 1 WHERE product_id = 1;
COMMIT;

-- Transaction with rollback
BEGIN;
    UPDATE products SET price = price * 1.1;
    -- Oops, made a mistake
ROLLBACK;

-- Savepoints
BEGIN;
    INSERT INTO users (username, email) VALUES ('user1', 'user1@example.com');
    SAVEPOINT sp1;
    
    INSERT INTO users (username, email) VALUES ('user2', 'user2@example.com');
    SAVEPOINT sp2;
    
    INSERT INTO users (username, email) VALUES ('user3', 'user3@example.com');
    
    -- Rollback to sp2
    ROLLBACK TO SAVEPOINT sp2;
    
COMMIT;

-- Transaction isolation levels
BEGIN TRANSACTION ISOLATION LEVEL READ COMMITTED;
    SELECT * FROM products WHERE product_id = 1;
COMMIT;

BEGIN TRANSACTION ISOLATION LEVEL REPEATABLE READ;
    SELECT * FROM products;
COMMIT;

BEGIN TRANSACTION ISOLATION LEVEL SERIALIZABLE;
    UPDATE products SET stock_quantity = stock_quantity - 1 WHERE product_id = 1;
COMMIT;

-- Example: Transfer money between accounts
CREATE TABLE accounts (
    account_id SERIAL PRIMARY KEY,
    user_id INTEGER REFERENCES users(user_id),
    balance NUMERIC(10, 2) DEFAULT 0
);

BEGIN;
    -- Deduct from account 1
    UPDATE accounts SET balance = balance - 100 WHERE account_id = 1;
    
    -- Add to account 2
    UPDATE accounts SET balance = balance + 100 WHERE account_id = 2;
    
    -- Verify both accounts have valid balances
    SELECT * FROM accounts WHERE account_id IN (1, 2) AND balance < 0;
    
    -- If no negative balances, commit; otherwise rollback
COMMIT;

-- ============================================
-- 9. TRIGGERS - Automated Actions
-- ============================================

-- Create audit table
CREATE TABLE audit_log (
    audit_id SERIAL PRIMARY KEY,
    table_name VARCHAR(50),
    operation VARCHAR(10),
    old_data JSONB,
    new_data JSONB,
    changed_by VARCHAR(50),
    changed_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Trigger function for audit logging
CREATE OR REPLACE FUNCTION audit_trigger_func()
RETURNS TRIGGER AS $$
BEGIN
    IF TG_OP = 'INSERT' THEN
        INSERT INTO audit_log (table_name, operation, new_data, changed_by)
        VALUES (TG_TABLE_NAME, TG_OP, row_to_json(NEW), current_user);
        RETURN NEW;
    ELSIF TG_OP = 'UPDATE' THEN
        INSERT INTO audit_log (table_name, operation, old_data, new_data, changed_by)
        VALUES (TG_TABLE_NAME, TG_OP, row_to_json(OLD), row_to_json(NEW), current_user);
        RETURN NEW;
    ELSIF TG_OP = 'DELETE' THEN
        INSERT INTO audit_log (table_name, operation, old_data, changed_by)
        VALUES (TG_TABLE_NAME, TG_OP, row_to_json(OLD), current_user);
        RETURN OLD;
    END IF;
END;
$$ LANGUAGE plpgsql;

-- Create trigger
CREATE TRIGGER users_audit_trigger
AFTER INSERT OR UPDATE OR DELETE ON users
FOR EACH ROW EXECUTE FUNCTION audit_trigger_func();

-- Trigger to update timestamp
CREATE OR REPLACE FUNCTION update_modified_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = CURRENT_TIMESTAMP;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

ALTER TABLE products ADD COLUMN updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP;

CREATE TRIGGER update_products_modtime
BEFORE UPDATE ON products
FOR EACH ROW EXECUTE FUNCTION update_modified_column();

-- Trigger to validate data
CREATE OR REPLACE FUNCTION validate_order_total()
RETURNS TRIGGER AS $$
DECLARE
    calculated_total NUMERIC(10, 2);
BEGIN
    SELECT SUM(quantity * price) INTO calculated_total
    FROM order_items
    WHERE order_id = NEW.order_id;
    
    NEW.total_amount = COALESCE(calculated_total, 0);
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER calculate_order_total
BEFORE INSERT OR UPDATE ON orders
FOR EACH ROW EXECUTE FUNCTION validate_order_total();

-- INSTEAD OF trigger for views
CREATE OR REPLACE FUNCTION update_electronics_view()
RETURNS TRIGGER AS $$
BEGIN
    UPDATE products
    SET name = NEW.name,
        price = NEW.price,
        stock_quantity = NEW.stock_quantity
    WHERE product_id = NEW.product_id AND category = 'Electronics';
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER electronics_update_trigger
INSTEAD OF UPDATE ON electronics_products
FOR EACH ROW EXECUTE FUNCTION update_electronics_view();

-- Drop trigger
DROP TRIGGER IF EXISTS users_audit_trigger ON users;

-- ============================================
-- 10. STORED PROCEDURES & FUNCTIONS
-- ============================================

-- Simple function
CREATE OR REPLACE FUNCTION get_user_order_count(p_user_id INTEGER)
RETURNS INTEGER AS $$
DECLARE
    order_count INTEGER;
BEGIN
    SELECT COUNT(*) INTO order_count
    FROM orders
    WHERE user_id = p_user_id;
    
    RETURN order_count;
END;
$$ LANGUAGE plpgsql;

-- Usage
SELECT get_user_order_count(1);

-- Function with multiple parameters
CREATE OR REPLACE FUNCTION calculate_discount(
    p_price NUMERIC,
    p_discount_percent NUMERIC
)
RETURNS NUMERIC AS $$
BEGIN
    RETURN p_price * (1 - p_discount_percent / 100);
END;
$$ LANGUAGE plpgsql;

-- Usage
SELECT calculate_discount(100, 10); -- Returns 90

-- Function returning table
CREATE OR REPLACE FUNCTION get_user_orders(p_user_id INTEGER)
RETURNS TABLE(
    order_id INTEGER,
    order_date TIMESTAMP,
    total_amount NUMERIC,
    status VARCHAR
) AS $$
BEGIN
    RETURN QUERY
    SELECT o.order_id, o.order_date, o.total_amount, o.status
    FROM orders o
    WHERE o.user_id = p_user_id
    ORDER BY o.order_date DESC;
END;
$$ LANGUAGE plpgsql;

-- Usage
SELECT * FROM get_user_orders(1);

-- Procedure (PostgreSQL 11+)
CREATE OR REPLACE PROCEDURE process_order(
    p_user_id INTEGER,
    p_product_id INTEGER,
    p_quantity INTEGER
)
LANGUAGE plpgsql AS $$
DECLARE
    v_order_id INTEGER;
    v_price NUMERIC;
    v_stock INTEGER;
BEGIN
    -- Check stock
    SELECT stock_quantity, price INTO v_stock, v_price
    FROM products
    WHERE product_id = p_product_id;
    
    IF v_stock < p_quantity THEN
        RAISE EXCEPTION 'Insufficient stock';
    END IF;
    
    -- Create order
    INSERT INTO orders (user_id, status)
    VALUES (p_user_id, 'pending')
    RETURNING order_id INTO v_order_id;
    
    -- Add order item
    INSERT INTO order_items (order_id, product_id, quantity, price)
    VALUES (v_order_id, p_product_id, p_quantity, v_price);
    
    -- Update stock
    UPDATE products
    SET stock_quantity = stock_quantity - p_quantity
    WHERE product_id = p_product_id;
    
    RAISE NOTICE 'Order % created successfully', v_order_id;
END;
$$;

-- Usage
CALL process_order(1, 1, 2);

-- Function with error handling
CREATE OR REPLACE FUNCTION safe_divide(numerator NUMERIC, denominator NUMERIC)
RETURNS NUMERIC AS $$
BEGIN
    IF denominator = 0 THEN
        RAISE EXCEPTION 'Division by zero';
    END IF;
    RETURN numerator / denominator;
EXCEPTION
    WHEN division_by_zero THEN
        RAISE NOTICE 'Cannot divide by zero, returning NULL';
        RETURN NULL;
END;
$$ LANGUAGE plpgsql;

-- Function with loops
CREATE OR REPLACE FUNCTION generate_report()
RETURNS TEXT AS $$
DECLARE
    rec RECORD;
    report TEXT := '';
BEGIN
    FOR rec IN SELECT username, email FROM users LOOP
        report := report || rec.username || ': ' || rec.email || E'\n';
    END LOOP;
    RETURN report;
END;
$$ LANGUAGE plpgsql;

-- Drop function/procedure
DROP FUNCTION IF EXISTS get_user_order_count(INTEGER);
DROP PROCEDURE IF EXISTS process_order(INTEGER, INTEGER, INTEGER);

-- ============================================
-- BONUS: Common Patterns and Best Practices
-- ============================================

-- Upsert (INSERT ... ON CONFLICT)
INSERT INTO products (product_id, name, price, stock_quantity, category)
VALUES (1, 'Laptop', 999.99, 50, 'Electronics')
ON CONFLICT (product_id) 
DO UPDATE SET 
    price = EXCLUDED.price,
    stock_quantity = EXCLUDED.stock_quantity;

-- Common Table Expressions (CTE)
WITH recent_orders AS (
    SELECT user_id, COUNT(*) as order_count
    FROM orders
    WHERE order_date > CURRENT_DATE - INTERVAL '30 days'
    GROUP BY user_id
)
SELECT u.username, COALESCE(ro.order_count, 0) as recent_orders
FROM users u
LEFT JOIN recent_orders ro ON u.user_id = ro.user_id;

-- Window functions
SELECT 
    username,
    created_at,
    ROW_NUMBER() OVER (ORDER BY created_at) as row_num,
    RANK() OVER (ORDER BY created_at) as rank,
    LAG(username) OVER (ORDER BY created_at) as previous_user
FROM users;

-- Array operations
SELECT 
    product_id,
    name,
    ARRAY['tag1', 'tag2', 'tag3'] as tags
FROM products;

-- JSON operations
SELECT 
    jsonb_build_object(
        'user_id', user_id,
        'username', username,
        'email', email
    ) as user_json
FROM users;
