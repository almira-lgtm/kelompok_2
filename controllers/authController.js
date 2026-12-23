const express = require('express');
const crypto = require('crypto');
const router = express.Router();
const db = require('../root/db');
const handleError = require('../utils/handleError');
const sesi = require('../utils/sesi');

// POST /login
router.post('/', (req, res) => {
  const { username, password } = req.body || {};
  if (!username || !password) {
    return res.status(400).json({ message: 'username dan password wajib diisi' });
  }
  db.query('SELECT * FROM pengguna WHERE username = ?', [username], (error, results) => {
    if (error) return handleError(res, error);
    if (results.length === 0 || results[0].password !== String(password)) {
      return res.status(401).json({ message: 'Username atau password salah' });
    }
    const token = crypto.randomBytes(32).toString('hex');
    sesi.set(token, { id: results[0].id, username: results[0].username });
    res.json({ message: 'Login berhasil', token });
  });
});

module.exports = router;
