const express = require('express');
const bodyParser = require('body-parser');
const wargaController = require('./controllers/wargaController');
const petugasController = require('./controllers/petugasController');
const pembayaranController = require('./controllers/pembayaranController');
const detailPembayaranController = require('./controllers/detailPembayaranController');
const pengeluaranController = require('./controllers/pengeluaranController');
const logging = require('./middleware/logging');           // TAMBAH

const app = express();
const PORT = 3000;

// Middleware logging: mencatat setiap request yang masuk
app.use(logging);                                          // TAMBAH

app.use(bodyParser.json());
app.use(bodyParser.urlencoded({ extended: true }));

// Halaman form (folder public)
app.use(express.static('public'));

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