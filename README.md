# User Data Storage & Submission System

Complete PostgreSQL-based system for storing and submitting user data with Node.js backend and HTML frontend.

## Features

- User registration with password hashing
- User login and authentication
- Profile management
- Form submissions with metadata
- Audit logging
- Transaction support
- JSONB data storage

## Setup

### 1. Database Setup

```bash
# Create PostgreSQL database
createdb your_database

# Run the SQL schema
psql -d your_database -f user-data-submission.sql
```

### 2. Install Dependencies

```bash
npm install
```

### 3. Configure Database

Edit `app.js` and update the database connection:

```javascript
const pool = new Pool({
    user: 'your_username',
    host: 'localhost',
    database: 'your_database',
    password: 'your_password',
    port: 5432,
});
```

### 4. Start Server

```bash
npm start
```

Visit `http://localhost:3000` in your browser.

## API Endpoints

- `POST /api/register` - Register new user
- `POST /api/login` - Login user
- `GET /api/profile/:userId` - Get user profile
- `PUT /api/profile/:userId` - Update user profile
- `POST /api/submit` - Submit form data
- `GET /api/submissions/:userId` - Get user submissions

## Database Schema

### Tables
- `users` - User accounts
- `user_profiles` - Extended user information
- `form_submissions` - Form data submissions
- `user_audit_log` - Audit trail

### Features
- Foreign key constraints
- Check constraints for validation
- Indexes for performance
- Triggers for auto-updates
- Stored procedures for complex operations
- Views for common queries

## Usage Examples

See `app.js` for JavaScript examples and `user-data-submission.sql` for SQL examples.
