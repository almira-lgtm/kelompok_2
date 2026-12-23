const express = require('express');
const bodyParser = require('body-parser');
const wargaController = require('./controllers/wargaController');
const petugasController = require('./controllers/petugasController');
const pembayaranController = require('./controllers/pembayaranController');
const detailPembayaranController = require('./controllers/detailPembayaranController');
const pengeluaranController = require('./controllers/pengeluaranController');
const authController = require('./controllers/authController');
const auth = require('./middleware/auth');
const sesi = require('./utils/sesi');
const logging = require('./middleware/logging');           // TAMBAH

const app = express();
const PORT = 3000;

// Middleware logging: mencatat setiap request yang masuk
app.use(logging);                                          // TAMBAH

app.use(bodyParser.json());
app.use(bodyParser.urlencoded({ extended: true }));

// Halaman form (folder public)
app.use(express.static('public'));

// Login tidak perlu token
app.use('/login', authController);

// Semua endpoint di bawah baris ini wajib login
app.use(auth);

// POST /logout: menghapus token yang sedang dipakai
app.post('/logout', (req, res) => {
  const token = req.headers.authorization.split(' ')[1];
  sesi.delete(token);
  res.json({ message: 'Logout berhasil' });
});

// Endpoint untuk kas RT
app.use('/warga', wargaController);
app.use('/petugas', petugasController);
app.use('/pembayaran', pembayaranController);
app.use('/detail-pembayaran', detailPembayaranController);
app.use('/pengeluaran', pengeluaranController);

// Jalankan server
app.listen(PORT, () => {
  console.log(`Server is running on http://localhost:${PORT}`);
});