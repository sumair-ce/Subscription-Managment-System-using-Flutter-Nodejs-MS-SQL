const express = require('express');
const sql = require('mssql');
const cors = require('cors');

const app = express();
app.use(cors());
app.use(express.json());

// SQL Server configuration
const dbConfig = {
    user: 'sa',
    password: 'sa1234',
    server: 'DESKTOP-B5E7SIR',
    database: 'ManagementDB',
    options: {
        trustServerCertificate: true
    }
};

// Signup Endpoint for Users
app.post('/signup', async (req, res) => {
    try {
        console.log('Signup Request Body:', req.body); // Debug logging
        const { name, email, password } = req.body;

        if (!name || !email || !password) {
            console.log('Missing name, email, or password');
            return res.status(400).json({ status: 'error', message: 'Name, email, and password are required' });
        }

        // Trim inputs to avoid whitespace issues
        const trimmedName = name.trim();
        const trimmedEmail = email.trim();
        const trimmedPassword = password.trim();
        console.log('Trimmed Name:', trimmedName);
        console.log('Trimmed Email:', trimmedEmail);
        console.log('Trimmed Password:', trimmedPassword);

        let pool = await sql.connect(dbConfig);
        
        // Check if email already exists
        let checkQuery = `
            SELECT id 
            FROM users 
            WHERE email = @email
        `;
        let checkResult = await pool.request()
            .input('email', sql.NVarChar, trimmedEmail)
            .query(checkQuery);

        if (checkResult.recordset.length > 0) {
            console.log('Email already exists');
            return res.status(400).json({ status: 'error', message: 'Email already exists' });
        }

        // Insert new user
        // In server.js, inside the /signup endpoint
let insertQuery = `
INSERT INTO users (name, email, password_hash, created_at)
OUTPUT INSERTED.id, INSERTED.name
VALUES (@name, @email, @password_hash, GETDATE())
`;
let insertResult = await pool.request()
.input('name', sql.NVarChar, trimmedName)
.input('email', sql.NVarChar, trimmedEmail)
.input('password_hash', sql.NVarChar, trimmedPassword)
.query(insertQuery);

console.log('User Created:', insertResult.recordset[0].name);
res.status(201).json({ 
status: 'success', 
userId: insertResult.recordset[0].id, 
userName: insertResult.recordset[0].name 
});
    } catch (err) {
        console.error('Error in /signup:', err);
        res.status(500).json({ status: 'error', message: `Server Error: ${err.message}` });
    }
});

// Login Endpoint for Admins
app.post('/login', async (req, res) => {
    try {
        console.log('Request Body:', req.body); // Debug logging
        const { email, password } = req.body;

        if (!email || !password) {
            console.log('Missing email or password');
            return res.status(400).send('Email and password are required');
        }

        // Trim inputs to avoid whitespace issues
        const trimmedEmail = email.trim();
        const trimmedPassword = password.trim();
        console.log('Trimmed Email:', trimmedEmail);
        console.log('Trimmed Password:', trimmedPassword);

        let pool = await sql.connect(dbConfig);
        let query = `
            SELECT name 
            FROM admin 
            WHERE email = @email AND password_hash = @password_hash
        `;

        let result = await pool.request()
            .input('email', sql.NVarChar, trimmedEmail)
            .input('password_hash', sql.NVarChar, trimmedPassword)
            .query(query);

        console.log('Query Result:', result.recordset); // Debug logging

        if (result.recordset.length > 0) {
            const adminName = result.recordset[0].name;
            console.log('Login Successful for:', adminName);
            res.status(200).json({ status: 'success', adminName });
        } else {
            console.log('No matching admin found');
            res.status(401).send('Invalid Credentials');
        }
    } catch (err) {
        console.error('Error in /login:', err);
        res.status(500).send(`Server Error: ${err.message}`);
    }
});

// Dashboard Analytics
app.get('/api/dashboard-analytics', async (req, res) => {
    try {
        let pool = await sql.connect(dbConfig);
        let result = await pool.request()
            .query(`
                SELECT 
                    (SELECT COUNT(*) FROM users) as total_users,
                    (SELECT COUNT(*) FROM subscriptions WHERE status = 'active') as active_subscriptions,
                    (SELECT SUM(amount) FROM payments WHERE status = 'success') as total_revenue,
                    4.5 as average_rating
            `);
        res.json(result.recordset[0]);
    } catch (err) {
        console.error('Error in /api/dashboard-analytics:', err);
        res.status(500).send(`Server Error: ${err.message}`);
    }
});

// Revenue Report
app.get('/api/revenue-report', async (req, res) => {
    try {
        const period = req.query.period || '7months';
        let pool = await sql.connect(dbConfig);
        let query = '';

        if (period === '7days') {
            query = `
                SELECT 
                    CONVERT(VARCHAR, p.timestamp, 1) as label,
                    SUM(CASE WHEN p.status = 'success' THEN p.amount ELSE 0 END) as total_amount,
                    SUM(CASE WHEN p.status = 'success' THEN p.amount * 0.8 END) as total_spending
                FROM payments p
                WHERE p.timestamp >= DATEADD(DAY, -7, GETDATE())
                GROUP BY CONVERT(VARCHAR, p.timestamp, 1)
                ORDER BY p.timestamp
            `;
        } else if (period === '7months') {
            query = `
                SELECT 
                    FORMAT(p.timestamp, 'MMM yyyy') as label,
                    SUM(CASE WHEN p.status = 'success' THEN p.amount ELSE 0 END) as total_amount,
                    SUM(CASE WHEN p.status = 'success' THEN p.amount * 0.8 END) as total_spending
                FROM payments p
                WHERE p.timestamp >= DATEADD(MONTH, -7, GETDATE())
                GROUP BY FORMAT(p.timestamp, 'MMM yyyy'), YEAR(p.timestamp), MONTH(p.timestamp)
                ORDER BY YEAR(p.timestamp), MONTH(p.timestamp)
            `;
        } else if (period === '7years') {
            query = `
                SELECT 
                    CAST(YEAR(p.timestamp) AS VARCHAR) as label,
                    SUM(CASE WHEN p.status = 'success' THEN p.amount ELSE 0 END) as total_amount,
                    SUM(CASE WHEN p.status = 'success' THEN p.amount * 0.8 END) as total_spending
                FROM payments p
                WHERE p.timestamp >= DATEADD(YEAR, -7, GETDATE())
                GROUP BY YEAR(p.timestamp)
                ORDER BY YEAR(p.timestamp)
            `;
        } else {
            return res.status(400).send('Invalid period parameter');
        }

        let result = await pool.request().query(query);
        
        const revenueData = result.recordset.map(row => ({
            label: row.label,
            total_amount: row.total_amount,
            total_spending: row.total_spending
        }));
        
        res.json(revenueData);
    } catch (err) {
        console.error('Error in /api/revenue-report:', err);
        res.status(500).send(`Server Error: ${err.message}`);
    }
});

app.get('/api/user-growth', async (req, res) => {
    try {
        let pool = await sql.connect(dbConfig);
        let query = `
            SELECT 
                FORMAT(u.created_at, 'MMM yyyy') as month,
                COUNT(*) as user_count
            FROM users u
            WHERE u.created_at >= DATEADD(MONTH, -12, GETDATE())
            GROUP BY FORMAT(u.created_at, 'MMM yyyy'), YEAR(u.created_at), MONTH(u.created_at)
            ORDER BY YEAR(u.created_at), MONTH(u.created_at)
        `;
        
        let result = await pool.request().query(query);
        
        const userGrowthData = result.recordset.map(row => ({
            month: row.month,
            user_count: row.user_count
        }));
        
        res.json(userGrowthData);
    } catch (err) {
        console.error('Error in /api/user-growth:', err);
        res.status(500).send(`Server Error: ${err.message}`);
    }
});

// Subscription Status
app.get('/api/subscription-status', async (req, res) => {
    try {
        let pool = await sql.connect(dbConfig);
        let query = `
            SELECT 
                status,
                COUNT(*) as count
            FROM subscriptions
            GROUP BY status
        `;
        
        let result = await pool.request().query(query);
        
        const subscriptionStatusData = result.recordset.map(row => ({
            status: row.status,
            count: row.count
        }));
        
        res.json(subscriptionStatusData);
    } catch (err) {
        console.error('Error in /api/subscription-status:', err);
        res.status(500).send(`Server Error: ${err.message}`);
    }
});

// Savings Data (Removed since Promotions container is replaced)
app.get('/api/savings', async (req, res) => {
    try {
        const savingsData = [];
        res.json(savingsData);
    } catch (err) {
        console.error('Error in /api/savings:', err);
        res.status(500).send(`Server Error: ${err.message}`);
    }
});

// Users Data (List)
app.get('/api/users', async (req, res) => {
    try {
        const search = req.query.search || '';
        const sort = req.query.sort || 'alphabetically';
        const products = req.query.product ? req.query.product.split(',') : [];
        let pool = await sql.connect(dbConfig);
        
        let orderBy = sort === 'by_date' ? 'created_at DESC' : 'name ASC';
        let searchCondition = search ? `AND LOWER(u.name) LIKE LOWER('%${search}%')` : '';
        let productCondition = products.length > 0 ? `AND pr.name IN (${products.map((_, i) => `@product${i}`).join(',')})` : '';
        
        let query = `
            SELECT DISTINCT 
                u.id,
                u.name,
                u.email,
                'user' as role,
                u.created_at,
                (SELECT COUNT(*) FROM subscriptions s WHERE s.user_id = u.id) as order_count,
                (SELECT COUNT(*) FROM activity_logs al WHERE al.user_id = u.id) as login_count
            FROM users u
            LEFT JOIN subscriptions s ON u.id = s.user_id
            LEFT JOIN plans p ON s.plan_id = p.id
            LEFT JOIN products pr ON p.product_id = pr.id
            WHERE 1=1
            ${searchCondition}
            ${productCondition}
            ORDER BY ${orderBy}
        `;
        
        let request = pool.request();
        if (products.length > 0) {
            products.forEach((product, index) => {
                request.input(`product${index}`, sql.NVarChar, product);
            });
        }
        
        let result = await request.query(query);
        res.json(result.recordset);
    } catch (err) {
        console.error('Error in /api/users:', err);
        res.status(500).send(`Server Error: ${err.message}`);
    }
});

// Update User by ID
app.put('/api/users/:id', async (req, res) => {
    try {
        const userId = parseInt(req.params.id);
        if (isNaN(userId)) {
            return res.status(400).send('Invalid user ID');
        }
        const { name, email, role } = req.body;
        
        if (!name || !email || !role) {
            return res.status(400).send('Name, email, and role are required');
        }
        
        let pool = await sql.connect(dbConfig);
        
        let query;
        if (role === 'user') {
            query = `
                UPDATE users
                SET name = @name, email = @email
                WHERE id = @userId
            `;
        } else if (role === 'admin') {
            query = `
                UPDATE admin
                SET name = @name, email = @email
                WHERE id = @userId
            `;
        } else {
            return res.status(400).send('Invalid role');
        }
        
        let result = await pool.request()
            .input('userId', sql.Int, userId)
            .input('name', sql.NVarChar, name)
            .input('email', sql.NVarChar, email)
            .query(query);
        
        if (result.rowsAffected[0] === 0) {
            return res.status(404).send('User not found');
        }
        
        res.status(200).send('User updated successfully');
    } catch (err) {
        console.error('Error in /api/users/:id (PUT):', err);
        res.status(500).send(`Server Error: ${err.message}`);
    }
});

app.get('/api/plans', async (req, res) => {
    try {
        const productName = req.query.product || ''; // Get the product name from query parameter
        let pool = await sql.connect(dbConfig);
        let query = `
            SELECT p.id, p.name, p.price, p.duration_days
            FROM plans p
            JOIN products pr ON p.product_id = pr.id
            ${productName ? 'WHERE pr.name = @productName' : ''}
            ORDER BY p.name
        `;
        
        let request = pool.request();
        if (productName) {
            request.input('productName', sql.NVarChar, productName);
        }

        let result = await request.query(query);
        res.json(result.recordset);
    } catch (err) {
        console.error('Error in /api/plans:', err);
        res.status(500).send(`Server Error: ${err.message}`);
    }
});

app.get('/api/subscriptions/:userId', async (req, res) => {
    try {
        const userId = parseInt(req.params.userId);
        if (isNaN(userId)) {
            return res.status(400).send('Invalid user ID');
        }
        let pool = await sql.connect(dbConfig);
        
        let query = `
            SELECT 
                s.id,
                s.plan_id,
                ISNULL(CONCAT(pr.name, ' ', p.name), 'No Plan') as plan_name,
                p.price,
                p.duration_days,
                s.status,
                s.start_date,
                s.end_date
            FROM subscriptions s
            LEFT JOIN plans p ON s.plan_id = p.id
            LEFT JOIN products pr ON p.product_id = pr.id
            WHERE s.user_id = @userId
            ORDER BY s.start_date DESC
        `;
        
        let result = await pool.request()
            .input('userId', sql.Int, userId)
            .query(query);
        
        res.json(result.recordset);
    } catch (err) {
        console.error('Error in /api/subscriptions/:userId:', err);
        res.status(500).send(`Server Error: ${err.message}`);
    }
});

// Update or Create User Subscription
app.put('/api/subscriptions/:userId', async (req, res) => {
    try {
        const userId = parseInt(req.params.userId);
        if (isNaN(userId)) {
            return res.status(400).send('Invalid user ID');
        }
        const { plan_id, status, start_date, end_date } = req.body;
        
        if (!plan_id || !status || !start_date || !end_date) {
            return res.status(400).send('Plan ID, status, start date, and end date are required');
        }
        
        // Validate status
        const validStatuses = ['active', 'inactive', 'canceled', 'expired'];
        if (!validStatuses.includes(status)) {
            return res.status(400).send('Invalid status value');
        }
        
        let pool = await sql.connect(dbConfig);
        
        // Check if subscription exists
        let checkQuery = `
            SELECT id
            FROM subscriptions
            WHERE user_id = @userId
        `;
        let checkResult = await pool.request()
            .input('userId', sql.Int, userId)
            .query(checkQuery);
        
        if (checkResult.recordset.length > 0) {
            // Update existing subscription
            let updateQuery = `
                UPDATE subscriptions
                SET plan_id = @planId, status = @status, start_date = @startDate, end_date = @endDate
                WHERE user_id = @userId
            `;
            let updateResult = await pool.request()
                .input('userId', sql.Int, userId)
                .input('planId', sql.Int, plan_id)
                .input('status', sql.NVarChar, status)
                .input('startDate', sql.DateTime, new Date(start_date))
                .input('endDate', sql.DateTime, new Date(end_date))
                .query(updateQuery);
            
            if (updateResult.rowsAffected[0] === 0) {
                return res.status(404).send('Subscription not found');
            }
            
            res.status(200).send('Subscription updated successfully');
        } else {
            // Create new subscription
            let insertQuery = `
                INSERT INTO subscriptions (user_id, plan_id, status, start_date, end_date)
                VALUES (@userId, @planId, @status, @startDate, @endDate)
            `;
            let insertResult = await pool.request()
                .input('userId', sql.Int, userId)
                .input('planId', sql.Int, plan_id)
                .input('status', sql.NVarChar, status)
                .input('startDate', sql.DateTime, new Date(start_date))
                .input('endDate', sql.DateTime, new Date(end_date))
                .query(insertQuery);
            
            res.status(201).send('Subscription created successfully');
        }
    } catch (err) {
        console.error('Error in /api/subscriptions/:userId (PUT):', err);
        res.status(500).send(`Server Error: ${err.message}`);
    }
});

// Get User Payments
app.get('/api/payments/:userId', async (req, res) => {
    try {
        const userId = parseInt(req.params.userId);
        if (isNaN(userId)) {
            return res.status(400).send('Invalid user ID');
        }
        let pool = await sql.connect(dbConfig);
        
        let query = `
            SELECT 
                p.id,
                p.amount,
                p.method,
                p.status,
                p.timestamp,
                s.id as subscription_id,
                CONCAT(pr.name, ' ', pl.name) as plan_name,
                pl.price,
                pl.duration_days
            FROM payments p
            LEFT JOIN subscriptions s ON p.subscription_id = s.id
            LEFT JOIN plans pl ON s.plan_id = pl.id
            LEFT JOIN products pr ON pl.product_id = pr.id
            WHERE p.user_id = @userId
            ORDER BY p.timestamp DESC
        `;
        
        let result = await pool.request()
            .input('userId', sql.Int, userId)
            .query(query);
        
        res.json(result.recordset);
    } catch (err) {
        console.error('Error in /api/payments/:userId:', err);
        res.status(500).send(`Server Error: ${err.message}`);
    }
});

// Update Payment by ID
app.put('/api/payments/:id', async (req, res) => {
    try {
        const paymentId = parseInt(req.params.id);
        if (isNaN(paymentId)) {
            return res.status(400).send('Invalid payment ID');
        }
        const { amount, method, status, timestamp } = req.body;
        
        if (!amount || !method || !status || !timestamp) {
            return res.status(400).send('Amount, method, status, and timestamp are required');
        }
        
        // Validate status and method
        const validStatuses = ['success', 'pending', 'failed'];
        const validMethods = ['credit_card', 'paypal', 'bank_transfer'];
        if (!validStatuses.includes(status)) {
            return res.status(400).send('Invalid status value');
        }
        if (!validMethods.includes(method)) {
            return res.status(400).send('Invalid payment method');
        }
        
        let pool = await sql.connect(dbConfig);
        
        let query = `
            UPDATE payments
            SET amount = @amount, method = @method, status = @status, timestamp = @timestamp
            WHERE id = @paymentId
        `;
        
        let result = await pool.request()
            .input('paymentId', sql.Int, paymentId)
            .input('amount', sql.Float, amount)
            .input('method', sql.NVarChar, method)
            .input('status', sql.NVarChar, status)
            .input('timestamp', sql.DateTime, new Date(timestamp))
            .query(query);
        
        if (result.rowsAffected[0] === 0) {
            return res.status(404).send('Payment not found');
        }
        
        res.status(200).send('Payment updated successfully');
    } catch (err) {
        console.error('Error in /api/payments/:id (PUT):', err);
        res.status(500).send(`Server Error: ${err.message}`);
    }
});

app.get('/api/products', async (req, res) => {
    try {
        let pool = await sql.connect(dbConfig);
        let query = `
            SELECT name, description
            FROM products
            ORDER BY name
        `;
        
        let result = await pool.request().query(query);
        res.json(result.recordset);
    } catch (err) {
        console.error('Error in /api/products:', err);
        res.status(500).send(`Server Error: ${err.message}`);
    }
});

// Subscribe Endpoint for User
// Subscribe Endpoint for Users
app.post('/subscribe', async (req, res) => {
    try {
        console.log('Subscribe Request Body:', req.body);
        const { userId, planId, startDate, endDate, amount, method } = req.body;

        if (!userId || !planId || !startDate || !endDate || !amount || !method) {
            console.log('Missing required fields');
            return res.status(400).json({ status: 'error', message: 'All fields are required' });
        }

        let pool = await sql.connect(dbConfig);

        // Insert into subscriptions table
        let subscriptionQuery = `
            INSERT INTO subscriptions (user_id, plan_id, start_date, end_date, status)
            OUTPUT INSERTED.id
            VALUES (@userId, @planId, @startDate, @endDate, 'active')
        `;
        let subscriptionResult = await pool.request()
            .input('userId', sql.Int, userId)
            .input('planId', sql.Int, planId)
            .input('startDate', sql.Date, new Date(startDate))
            .input('endDate', sql.Date, new Date(endDate))
            .query(subscriptionQuery);

        const subscriptionId = subscriptionResult.recordset[0].id;

        // Insert into payments table
        let paymentQuery = `
            INSERT INTO payments (user_id, subscription_id, amount, method, status, timestamp)
            VALUES (@userId, @subscriptionId, @amount, @method, 'success', GETDATE())
        `;
        await pool.request()
            .input('userId', sql.Int, userId)
            .input('subscriptionId', sql.Int, subscriptionId)
            .input('amount', sql.Decimal(10, 2), amount)
            .input('method', sql.NVarChar, method)
            .query(paymentQuery);

        console.log('Subscription and Payment Created for User:', userId);
        res.status(201).json({ status: 'success', message: 'Subscription and payment created successfully' });
    } catch (err) {
        console.error('Error in /subscribe:', err);
        res.status(500).json({ status: 'error', message: `Server Error: ${err.message}` });
    }
});
const PORT = process.env.PORT || 3000;
app.listen(PORT, () => {
    console.log(`Server running on port ${PORT}`);
});