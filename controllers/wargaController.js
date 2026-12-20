const express = require('express');
const router = express.Router();
const db = require('../root/db');
const validasiWarga = require('../middleware/validasiWarga');   // TAMBAH
const auth = require('../middleware/auth');                     // TAMBAH

// GET /warga
router.get('/', (req, res) => {
  db.query('SELECT * FROM warga', (error, results) => {
    if (error) {
      console.error('Error fetching warga:', error);
      res.status(500).json({ message: 'Internal Server Error' });
    } else {
      res.json(results);
    }
  });
});

// GET /warga/:no_kk
router.get('/:no_kk', (req, res) => {
  const wargaNoKk = req.params.no_kk;
  db.query('SELECT * FROM warga WHERE no_kk = ?', [wargaNoKk], (error, results) => {
    if (error) {
      console.error('Error fetching warga:', error);
      res.status(500).json({ message: 'Internal Server Error' });
    } else if (results.length === 0) {
      res.status(404).json({ message: 'Warga not found' });
    } else {
      res.json(results[0]);
    }
  });
});

// PUT /warga/:no_kk
router.put('/:no_kk', (req, res) => {
  const wargaNoKk = req.params.no_kk;
  const { nama } = req.body;
  db.query('UPDATE warga SET nama = ? WHERE no_kk = ?',
  [nama, wargaNoKk], (error) => {
    if (error) {
      console.error('Error updating warga:', error);
      res.status(500).json({ message: 'Internal Server Error' });
    } else {
      res.json("Updating warga Successfully");
    }
  });
});


// POST /warga
router.post('/', validasiWarga, (req, res) => {                 // UBAH: tambah validasiWarga
  const { no_kk, nama } = req.body;
  db.query('INSERT INTO warga (no_kk, nama) VALUES (?, ?)',
  [no_kk, nama], (error) => {
    if (error) {
      console.error('Error adding warga:', error);
      res.status(500).json({ message: 'Internal Server Error' });
    } else {
      res.status(201).json("Adding warga Successfully");
    }
  });
});

// DELETE /warga/:no_kk
router.delete('/:no_kk', auth, (req, res) => {                  // UBAH: tambah auth
  const wargaNoKk = req.params.no_kk;
  db.query('DELETE FROM warga WHERE no_kk = ?', [wargaNoKk], (error, result) => {
    if (error) {
      console.error('Error deleting warga:', error);
      res.status(500).json({ message: 'Internal Server Error' });
    } else if (result.affectedRows === 0) {
      res.status(404).json({ message: 'Warga not found' });
    } else {
      res.json("Deleting warga Successfully");
    }
  });
});

module.exports = router;