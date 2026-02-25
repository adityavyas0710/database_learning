// ============================================
// Express Server - User Data API
// ============================================

const express = require('express');
const cors = require('cors');
const {
    registerUser,
    loginUser,
    getUserProfile,
    updateUserProfile,
    submitForm,
    getUserSubmissions
} = require('./app');

const app = express();
const PORT = 3000;

// Middleware
app.use(cors());
app.use(express.json());
app.use(express.static('.')); // Serve HTML file

// ============================================
// API ROUTES
// ============================================

// Register new user
app.post('/api/register', async (req, res) => {
    const result = await registerUser(req.body);
    res.json(result);
});

// Login user
app.post('/api/login', async (req, res) => {
    const { email, password } = req.body;
    const result = await loginUser(email, password);
    res.json(result);
});

// Get user profile
app.get('/api/profile/:userId', async (req, res) => {
    const result = await getUserProfile(req.params.userId);
    res.json(result);
});

// Update user profile
app.put('/api/profile/:userId', async (req, res) => {
    const result = await updateUserProfile(req.params.userId, req.body);
    res.json(result);
});

// Submit form
app.post('/api/submit', async (req, res) => {
    const { userId, formType, formData } = req.body;
    const metadata = {
        ipAddress: req.ip,
        userAgent: req.get('user-agent')
    };
    const result = await submitForm(userId, formType, formData, metadata);
    res.json(result);
});

// Get user submissions
app.get('/api/submissions/:userId', async (req, res) => {
    const limit = req.query.limit || 10;
    const result = await getUserSubmissions(req.params.userId, limit);
    res.json(result);
});

// Start server
app.listen(PORT, () => {
    console.log(`Server running on http://localhost:${PORT}`);
});
