-- ============================================
-- User Data Storage & Submission System
-- ============================================

-- ============================================
-- 1. DATABASE SCHEMA
-- ============================================

-- Users table with comprehensive fields
CREATE TABLE users (
    user_id SERIAL PRIMARY KEY,
    username VARCHAR(50) NOT NULL UNIQUE,
    email VARCHAR(100) NOT NULL UNIQUE,
    password_hash VARCHAR(255) NOT NULL,
    first_name VARCHAR(50),
    last_name VARCHAR(50),
    phone VARCHAR(20),
    date_of_birth DATE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    last_login TIMESTAMP,
    is_active BOOLEAN DEFAULT true,
    is_verified BOOLEAN DEFAULT false
);

-- User profiles (additional information)
CREATE TABLE user_profiles (
    profile_id SERIAL PRIMARY KEY,
    user_id INTEGER NOT NULL UNIQUE REFERENCES users(user_id) ON DELETE CASCADE,
    bio TEXT,
    avatar_url VARCHAR(255),
    address_line1 VARCHAR(100),
    address_line2 VARCHAR(100),
    city VARCHAR(50),
    state VARCHAR(50),
    postal_code VARCHAR(20),
    country VARCHAR(50),
    preferences JSONB DEFAULT '{}'::jsonb,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Form submissions table (generic form data)
CREATE TABLE form_submissions (
    submission_id SERIAL PRIMARY KEY,
    user_id INTEGER REFERENCES users(user_id) ON DELETE SET NULL,
    form_type VARCHAR(50) NOT NULL,
    form_data JSONB NOT NULL,
    status VARCHAR(20) DEFAULT 'pending',
    submitted_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    processed_at TIMESTAMP,
    ip_address INET,
    user_agent TEXT
);

-- Audit log for tracking changes
CREATE TABLE user_audit_log (
    log_id SERIAL PRIMARY KEY,
    user_id INTEGER REFERENCES users(user_id) ON DELETE CASCADE,
    action VARCHAR(50) NOT NULL,
    old_data JSONB,
    new_data JSONB,
    changed_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    changed_by VARCHAR(50)
);

-- ============================================
-- 2. CONSTRAINTS & INDEXES
-- ============================================

-- Email validation
ALTER TABLE users 
ADD CONSTRAINT chk_email_format 
CHECK (email ~* '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$');

-- Phone validation (optional format)
ALTER TABLE users 
ADD CONSTRAINT chk_phone_format 
CHECK (phone IS NULL OR phone ~* '^\+?[0-9\s\-\(\)]+$');

-- Status validation
ALTER TABLE form_submissions 
ADD CONSTRAINT chk_status_valid 
CHECK (status IN ('pending', 'processing', 'approved', 'rejected', 'completed'));

-- Indexes for performance
CREATE INDEX idx_users_email ON users(email);
CREATE INDEX idx_users_username ON users(username);
CREATE INDEX idx_users_active ON users(is_active) WHERE is_active = true;
CREATE INDEX idx_form_submissions_user ON form_submissions(user_id);
CREATE INDEX idx_form_submissions_type ON form_submissions(form_type);
CREATE INDEX idx_form_submissions_status ON form_submissions(status);
CREATE INDEX idx_form_data_gin ON form_submissions USING GIN(form_data);

-- ============================================
-- 3. TRIGGERS FOR AUTO-UPDATES
-- ============================================

-- Update timestamp trigger function
CREATE OR REPLACE FUNCTION update_timestamp()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = CURRENT_TIMESTAMP;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Apply to users table
CREATE TRIGGER users_update_timestamp
BEFORE UPDATE ON users
FOR EACH ROW EXECUTE FUNCTION update_timestamp();

-- Apply to user_profiles table
CREATE TRIGGER profiles_update_timestamp
BEFORE UPDATE ON user_profiles
FOR EACH ROW EXECUTE FUNCTION update_timestamp();

-- Audit trigger for user changes
CREATE OR REPLACE FUNCTION audit_user_changes()
RETURNS TRIGGER AS $$
BEGIN
    IF TG_OP = 'UPDATE' THEN
        INSERT INTO user_audit_log (user_id, action, old_data, new_data, changed_by)
        VALUES (
            NEW.user_id,
            'UPDATE',
            row_to_json(OLD)::jsonb,
            row_to_json(NEW)::jsonb,
            current_user
        );
    ELSIF TG_OP = 'INSERT' THEN
        INSERT INTO user_audit_log (user_id, action, new_data, changed_by)
        VALUES (
            NEW.user_id,
            'INSERT',
            row_to_json(NEW)::jsonb,
            current_user
        );
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER users_audit_trigger
AFTER INSERT OR UPDATE ON users
FOR EACH ROW EXECUTE FUNCTION audit_user_changes();

-- ============================================
-- 4. STORED PROCEDURES FOR USER OPERATIONS
-- ============================================

-- Register new user
CREATE OR REPLACE FUNCTION register_user(
    p_username VARCHAR,
    p_email VARCHAR,
    p_password_hash VARCHAR,
    p_first_name VARCHAR DEFAULT NULL,
    p_last_name VARCHAR DEFAULT NULL
)
RETURNS INTEGER AS $$
DECLARE
    v_user_id INTEGER;
BEGIN
    -- Insert user
    INSERT INTO users (username, email, password_hash, first_name, last_name)
    VALUES (p_username, p_email, p_password_hash, p_first_name, p_last_name)
    RETURNING user_id INTO v_user_id;
    
    -- Create empty profile
    INSERT INTO user_profiles (user_id)
    VALUES (v_user_id);
    
    RETURN v_user_id;
EXCEPTION
    WHEN unique_violation THEN
        RAISE EXCEPTION 'Username or email already exists';
    WHEN OTHERS THEN
        RAISE EXCEPTION 'Error creating user: %', SQLERRM;
END;
$$ LANGUAGE plpgsql;

-- Update user profile
CREATE OR REPLACE PROCEDURE update_user_profile(
    p_user_id INTEGER,
    p_bio TEXT DEFAULT NULL,
    p_address_line1 VARCHAR DEFAULT NULL,
    p_city VARCHAR DEFAULT NULL,
    p_state VARCHAR DEFAULT NULL,
    p_postal_code VARCHAR DEFAULT NULL,
    p_country VARCHAR DEFAULT NULL
)
LANGUAGE plpgsql AS $$
BEGIN
    UPDATE user_profiles
    SET 
        bio = COALESCE(p_bio, bio),
        address_line1 = COALESCE(p_address_line1, address_line1),
        city = COALESCE(p_city, city),
        state = COALESCE(p_state, state),
        postal_code = COALESCE(p_postal_code, postal_code),
        country = COALESCE(p_country, country)
    WHERE user_id = p_user_id;
    
    IF NOT FOUND THEN
        RAISE EXCEPTION 'User profile not found';
    END IF;
END;
$$;

-- Submit form data
CREATE OR REPLACE FUNCTION submit_form(
    p_user_id INTEGER,
    p_form_type VARCHAR,
    p_form_data JSONB,
    p_ip_address INET DEFAULT NULL,
    p_user_agent TEXT DEFAULT NULL
)
RETURNS INTEGER AS $$
DECLARE
    v_submission_id INTEGER;
BEGIN
    INSERT INTO form_submissions (
        user_id, 
        form_type, 
        form_data, 
        ip_address, 
        user_agent
    )
    VALUES (
        p_user_id,
        p_form_type,
        p_form_data,
        p_ip_address,
        p_user_agent
    )
    RETURNING submission_id INTO v_submission_id;
    
    RETURN v_submission_id;
END;
$$ LANGUAGE plpgsql;

-- Get user with profile
CREATE OR REPLACE FUNCTION get_user_details(p_user_id INTEGER)
RETURNS TABLE(
    user_id INTEGER,
    username VARCHAR,
    email VARCHAR,
    first_name VARCHAR,
    last_name VARCHAR,
    phone VARCHAR,
    bio TEXT,
    city VARCHAR,
    country VARCHAR,
    created_at TIMESTAMP,
    is_active BOOLEAN
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        u.user_id,
        u.username,
        u.email,
        u.first_name,
        u.last_name,
        u.phone,
        p.bio,
        p.city,
        p.country,
        u.created_at,
        u.is_active
    FROM users u
    LEFT JOIN user_profiles p ON u.user_id = p.user_id
    WHERE u.user_id = p_user_id;
END;
$$ LANGUAGE plpgsql;

-- ============================================
-- 5. EXAMPLE USAGE - INSERTING DATA
-- ============================================

-- Register a new user
SELECT register_user(
    'john_doe',
    'john@example.com',
    '$2a$10$abcdefghijklmnopqrstuvwxyz', -- hashed password
    'John',
    'Doe'
);

-- Insert user directly
INSERT INTO users (username, email, password_hash, first_name, last_name, phone)
VALUES 
    ('jane_smith', 'jane@example.com', '$2a$10$hashedpassword', 'Jane', 'Smith', '+1234567890'),
    ('bob_wilson', 'bob@example.com', '$2a$10$hashedpassword', 'Bob', 'Wilson', '+0987654321');

-- Update user profile
CALL update_user_profile(
    1,
    'Software developer and tech enthusiast',
    '123 Main Street',
    'New York',
    'NY',
    '10001',
    'USA'
);

-- Submit a contact form
SELECT submit_form(
    1,
    'contact',
    '{"subject": "Product Inquiry", "message": "I would like more information", "priority": "high"}'::jsonb,
    '192.168.1.1'::inet,
    'Mozilla/5.0 (Windows NT 10.0; Win64; x64)'
);

-- Submit a registration form
SELECT submit_form(
    2,
    'registration',
    '{"company": "Tech Corp", "position": "Developer", "experience": 5}'::jsonb
);

-- ============================================
-- 6. QUERYING USER DATA
-- ============================================

-- Get all active users
SELECT user_id, username, email, first_name, last_name, created_at
FROM users
WHERE is_active = true
ORDER BY created_at DESC;

-- Get user with profile details
SELECT * FROM get_user_details(1);

-- Get user submissions
SELECT 
    fs.submission_id,
    fs.form_type,
    fs.form_data,
    fs.status,
    fs.submitted_at,
    u.username
FROM form_submissions fs
JOIN users u ON fs.user_id = u.user_id
WHERE fs.user_id = 1
ORDER BY fs.submitted_at DESC;

-- Search users by email or username
SELECT user_id, username, email, first_name, last_name
FROM users
WHERE email ILIKE '%john%' OR username ILIKE '%john%';

-- Get users with complete profiles
SELECT 
    u.username,
    u.email,
    p.city,
    p.country
FROM users u
INNER JOIN user_profiles p ON u.user_id = p.user_id
WHERE p.city IS NOT NULL AND p.country IS NOT NULL;

-- ============================================
-- 7. UPDATING USER DATA
-- ============================================

-- Update user basic info
UPDATE users
SET 
    first_name = 'Jonathan',
    last_name = 'Doe',
    phone = '+1234567890'
WHERE user_id = 1;

-- Update email
UPDATE users
SET email = 'newemail@example.com'
WHERE user_id = 1;

-- Update profile information
UPDATE user_profiles
SET 
    bio = 'Updated bio text',
    address_line1 = '456 New Street',
    city = 'Los Angeles',
    state = 'CA',
    postal_code = '90001'
WHERE user_id = 1;

-- Update user preferences (JSONB)
UPDATE user_profiles
SET preferences = preferences || '{"theme": "dark", "notifications": true}'::jsonb
WHERE user_id = 1;

-- Mark user as verified
UPDATE users
SET is_verified = true
WHERE user_id = 1;

-- Update last login
UPDATE users
SET last_login = CURRENT_TIMESTAMP
WHERE user_id = 1;

-- Update form submission status
UPDATE form_submissions
SET 
    status = 'approved',
    processed_at = CURRENT_TIMESTAMP
WHERE submission_id = 1;

-- ============================================
-- 8. BATCH OPERATIONS
-- ============================================

-- Insert multiple users at once
INSERT INTO users (username, email, password_hash, first_name, last_name)
VALUES 
    ('user1', 'user1@example.com', '$2a$10$hash1', 'User', 'One'),
    ('user2', 'user2@example.com', '$2a$10$hash2', 'User', 'Two'),
    ('user3', 'user3@example.com', '$2a$10$hash3', 'User', 'Three')
RETURNING user_id, username;

-- Update multiple users
UPDATE users
SET is_active = false
WHERE last_login < CURRENT_TIMESTAMP - INTERVAL '1 year';

-- Bulk update form status
UPDATE form_submissions
SET status = 'completed'
WHERE status = 'approved' 
  AND processed_at < CURRENT_TIMESTAMP - INTERVAL '7 days';

-- ============================================
-- 9. ADVANCED QUERIES
-- ============================================

-- Users with submission count
SELECT 
    u.user_id,
    u.username,
    u.email,
    COUNT(fs.submission_id) as submission_count
FROM users u
LEFT JOIN form_submissions fs ON u.user_id = fs.user_id
GROUP BY u.user_id, u.username, u.email
ORDER BY submission_count DESC;

-- Recent submissions with user details
SELECT 
    fs.submission_id,
    u.username,
    u.email,
    fs.form_type,
    fs.form_data->>'subject' as subject,
    fs.status,
    fs.submitted_at
FROM form_submissions fs
JOIN users u ON fs.user_id = u.user_id
WHERE fs.submitted_at > CURRENT_TIMESTAMP - INTERVAL '7 days'
ORDER BY fs.submitted_at DESC;

-- Users by country
SELECT 
    p.country,
    COUNT(u.user_id) as user_count
FROM users u
JOIN user_profiles p ON u.user_id = p.user_id
WHERE p.country IS NOT NULL
GROUP BY p.country
ORDER BY user_count DESC;

-- Search in JSONB form data
SELECT 
    submission_id,
    user_id,
    form_type,
    form_data
FROM form_submissions
WHERE form_data @> '{"priority": "high"}'::jsonb;

-- ============================================
-- 10. TRANSACTION EXAMPLE
-- ============================================

-- Complete user registration with transaction
BEGIN;
    -- Insert user
    INSERT INTO users (username, email, password_hash, first_name, last_name)
    VALUES ('new_user', 'newuser@example.com', '$2a$10$hash', 'New', 'User')
    RETURNING user_id;
    
    -- Insert profile (use the returned user_id)
    INSERT INTO user_profiles (user_id, city, country)
    VALUES (currval('users_user_id_seq'), 'Boston', 'USA');
    
    -- Log the registration
    INSERT INTO form_submissions (user_id, form_type, form_data)
    VALUES (
        currval('users_user_id_seq'),
        'registration',
        '{"source": "web", "referrer": "google"}'::jsonb
    );
COMMIT;

-- ============================================
-- 11. VIEWS FOR COMMON QUERIES
-- ============================================

-- Active users with profiles
CREATE VIEW active_users_view AS
SELECT 
    u.user_id,
    u.username,
    u.email,
    u.first_name,
    u.last_name,
    u.phone,
    p.city,
    p.state,
    p.country,
    u.created_at,
    u.last_login
FROM users u
LEFT JOIN user_profiles p ON u.user_id = p.user_id
WHERE u.is_active = true;

-- Pending submissions
CREATE VIEW pending_submissions_view AS
SELECT 
    fs.submission_id,
    u.username,
    u.email,
    fs.form_type,
    fs.form_data,
    fs.submitted_at,
    fs.ip_address
FROM form_submissions fs
JOIN users u ON fs.user_id = u.user_id
WHERE fs.status = 'pending'
ORDER BY fs.submitted_at ASC;

-- User activity summary
CREATE VIEW user_activity_summary AS
SELECT 
    u.user_id,
    u.username,
    u.email,
    u.created_at,
    u.last_login,
    COUNT(fs.submission_id) as total_submissions,
    MAX(fs.submitted_at) as last_submission
FROM users u
LEFT JOIN form_submissions fs ON u.user_id = fs.user_id
GROUP BY u.user_id, u.username, u.email, u.created_at, u.last_login;

-- Query views
SELECT * FROM active_users_view;
SELECT * FROM pending_submissions_view;
SELECT * FROM user_activity_summary WHERE total_submissions > 0;
