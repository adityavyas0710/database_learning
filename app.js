// ============================================
// Node.js Application - User Data Submission
// ============================================

const { Pool } = require('pg');
const bcrypt = require('bcrypt');

// Database connection
const pool = new Pool({
    user: 'your_username',
    host: 'localhost',
    database: 'your_database',
    password: 'your_password',
    port: 5432,
});

// ============================================
// USER REGISTRATION
// ============================================

async function registerUser(userData) {
    const { username, email, password, firstName, lastName, phone } = userData;
    
    try {
        // Hash password
        const passwordHash = await bcrypt.hash(password, 10);
        
        // Start transaction
        const client = await pool.connect();
        
        try {
            await client.query('BEGIN');
            
            // Insert user
            const userResult = await client.query(
                `INSERT INTO users (username, email, password_hash, first_name, last_name, phone)
                 VALUES ($1, $2, $3, $4, $5, $6)
                 RETURNING user_id, username, email`,
                [username, email, passwordHash, firstName, lastName, phone]
            );
            
            const userId = userResult.rows[0].user_id;
            
            // Create profile
            await client.query(
                `INSERT INTO user_profiles (user_id) VALUES ($1)`,
                [userId]
            );
            
            await client.query('COMMIT');
            
            return {
                success: true,
                user: userResult.rows[0]
            };
            
        } catch (error) {
            await client.query('ROLLBACK');
            throw error;
        } finally {
            client.release();
        }
        
    } catch (error) {
        console.error('Registration error:', error);
        return {
            success: false,
            error: error.message
        };
    }
}

// ============================================
// USER LOGIN
// ============================================

async function loginUser(email, password) {
    try {
        const result = await pool.query(
            `SELECT user_id, username, email, password_hash, is_active
             FROM users
             WHERE email = $1`,
            [email]
        );
        
        if (result.rows.length === 0) {
            return { success: false, error: 'User not found' };
        }
        
        const user = result.rows[0];
        
        if (!user.is_active) {
            return { success: false, error: 'Account is inactive' };
        }
        
        // Verify password
        const validPassword = await bcrypt.compare(password, user.password_hash);
        
        if (!validPassword) {
            return { success: false, error: 'Invalid password' };
        }
        
        // Update last login
        await pool.query(
            `UPDATE users SET last_login = CURRENT_TIMESTAMP WHERE user_id = $1`,
            [user.user_id]
        );
        
        return {
            success: true,
            user: {
                userId: user.user_id,
                username: user.username,
                email: user.email
            }
        };
        
    } catch (error) {
        console.error('Login error:', error);
        return { success: false, error: error.message };
    }
}

// ============================================
// GET USER PROFILE
// ============================================

async function getUserProfile(userId) {
    try {
        const result = await pool.query(
            `SELECT 
                u.user_id, u.username, u.email, u.first_name, u.last_name, 
                u.phone, u.created_at, u.is_verified,
                p.bio, p.avatar_url, p.address_line1, p.address_line2,
                p.city, p.state, p.postal_code, p.country, p.preferences
             FROM users u
             LEFT JOIN user_profiles p ON u.user_id = p.user_id
             WHERE u.user_id = $1`,
            [userId]
        );
        
        if (result.rows.length === 0) {
            return { success: false, error: 'User not found' };
        }
        
        return {
            success: true,
            profile: result.rows[0]
        };
        
    } catch (error) {
        console.error('Get profile error:', error);
        return { success: false, error: error.message };
    }
}

// ============================================
// UPDATE USER PROFILE
// ============================================

async function updateUserProfile(userId, profileData) {
    const {
        firstName, lastName, phone, bio, addressLine1, addressLine2,
        city, state, postalCode, country
    } = profileData;
    
    const client = await pool.connect();
    
    try {
        await client.query('BEGIN');
        
        // Update users table
        if (firstName || lastName || phone) {
            await client.query(
                `UPDATE users
                 SET first_name = COALESCE($1, first_name),
                     last_name = COALESCE($2, last_name),
                     phone = COALESCE($3, phone)
                 WHERE user_id = $4`,
                [firstName, lastName, phone, userId]
            );
        }
        
        // Update user_profiles table
        await client.query(
            `UPDATE user_profiles
             SET bio = COALESCE($1, bio),
                 address_line1 = COALESCE($2, address_line1),
                 address_line2 = COALESCE($3, address_line2),
                 city = COALESCE($4, city),
                 state = COALESCE($5, state),
                 postal_code = COALESCE($6, postal_code),
                 country = COALESCE($7, country)
             WHERE user_id = $8`,
            [bio, addressLine1, addressLine2, city, state, postalCode, country, userId]
        );
        
        await client.query('COMMIT');
        
        return { success: true, message: 'Profile updated successfully' };
        
    } catch (error) {
        await client.query('ROLLBACK');
        console.error('Update profile error:', error);
        return { success: false, error: error.message };
    } finally {
        client.release();
    }
}

// ============================================
// SUBMIT FORM DATA
// ============================================

async function submitForm(userId, formType, formData, metadata = {}) {
    try {
        const result = await pool.query(
            `INSERT INTO form_submissions (user_id, form_type, form_data, ip_address, user_agent)
             VALUES ($1, $2, $3, $4, $5)
             RETURNING submission_id, submitted_at`,
            [
                userId,
                formType,
                JSON.stringify(formData),
                metadata.ipAddress || null,
                metadata.userAgent || null
            ]
        );
        
        return {
            success: true,
            submission: result.rows[0]
        };
        
    } catch (error) {
        console.error('Form submission error:', error);
        return { success: false, error: error.message };
    }
}

// ============================================
// GET USER SUBMISSIONS
// ============================================

async function getUserSubmissions(userId, limit = 10) {
    try {
        const result = await pool.query(
            `SELECT submission_id, form_type, form_data, status, submitted_at, processed_at
             FROM form_submissions
             WHERE user_id = $1
             ORDER BY submitted_at DESC
             LIMIT $2`,
            [userId, limit]
        );
        
        return {
            success: true,
            submissions: result.rows
        };
        
    } catch (error) {
        console.error('Get submissions error:', error);
        return { success: false, error: error.message };
    }
}

// ============================================
// SEARCH USERS
// ============================================

async function searchUsers(searchTerm, limit = 20) {
    try {
        const result = await pool.query(
            `SELECT user_id, username, email, first_name, last_name, created_at
             FROM users
             WHERE (username ILIKE $1 OR email ILIKE $1 OR 
                    first_name ILIKE $1 OR last_name ILIKE $1)
               AND is_active = true
             ORDER BY created_at DESC
             LIMIT $2`,
            [`%${searchTerm}%`, limit]
        );
        
        return {
            success: true,
            users: result.rows
        };
        
    } catch (error) {
        console.error('Search users error:', error);
        return { success: false, error: error.message };
    }
}

// ============================================
// UPDATE USER PREFERENCES
// ============================================

async function updateUserPreferences(userId, preferences) {
    try {
        await pool.query(
            `UPDATE user_profiles
             SET preferences = preferences || $1::jsonb
             WHERE user_id = $2`,
            [JSON.stringify(preferences), userId]
        );
        
        return { success: true, message: 'Preferences updated' };
        
    } catch (error) {
        console.error('Update preferences error:', error);
        return { success: false, error: error.message };
    }
}

// ============================================
// EXAMPLE USAGE
// ============================================

async function examples() {
    // Register new user
    const newUser = await registerUser({
        username: 'john_doe',
        email: 'john@example.com',
        password: 'SecurePassword123!',
        firstName: 'John',
        lastName: 'Doe',
        phone: '+1234567890'
    });
    console.log('Registration:', newUser);
    
    // Login
    const login = await loginUser('john@example.com', 'SecurePassword123!');
    console.log('Login:', login);
    
    if (login.success) {
        const userId = login.user.userId;
        
        // Get profile
        const profile = await getUserProfile(userId);
        console.log('Profile:', profile);
        
        // Update profile
        const update = await updateUserProfile(userId, {
            bio: 'Software developer',
            city: 'New York',
            state: 'NY',
            country: 'USA'
        });
        console.log('Update:', update);
        
        // Submit form
        const submission = await submitForm(
            userId,
            'contact',
            {
                subject: 'Product Inquiry',
                message: 'I need more information',
                priority: 'high'
            },
            {
                ipAddress: '192.168.1.1',
                userAgent: 'Mozilla/5.0'
            }
        );
        console.log('Submission:', submission);
        
        // Get submissions
        const submissions = await getUserSubmissions(userId);
        console.log('Submissions:', submissions);
        
        // Update preferences
        const prefs = await updateUserPreferences(userId, {
            theme: 'dark',
            notifications: true,
            language: 'en'
        });
        console.log('Preferences:', prefs);
    }
}

// Export functions
module.exports = {
    registerUser,
    loginUser,
    getUserProfile,
    updateUserProfile,
    submitForm,
    getUserSubmissions,
    searchUsers,
    updateUserPreferences
};
