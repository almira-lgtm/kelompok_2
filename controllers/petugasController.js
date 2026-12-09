const express = require('express');
const router = express.Router();
const db = require('../root/db');
const handleError = require('../utils/handleError');

// GET /petugas  (cari: ?nama=  atau  ?jabatan=)
router.get('/', (req, res) => {
  let sql = 'SELECT * FROM petugas';
  const kondisi = [];
  const params = [];

  if (req.query.nama) {
    kondisi.push('nama LIKE ?');
    params.push(`%${req.query.nama}%`);
  }
  if (req.query.jabatan) {
    kondisi.push('jabatan LIKE ?');
    params.push(`%${req.query.jabatan}%`);
  }
  if (kondisi.length > 0) sql += ' WHERE ' + kondisi.join(' AND ');
  sql += ' ORDER BY id';

  db.query(sql, params, (error, results) => {
    if (error) return handleError(res, error);
    res.json(results);
  });
});

// GET /petugas/:id
router.get('/:id', (req, res) => {
  db.query('SELECT * FROM petugas WHERE id = ?', [req.params.id], (error, results) => {
    if (error) return handleError(res, error);
    if (results.length === 0) {
      return res.status(404).json({ message: 'Petugas not found' });
    }
    res.json(results[0]);
  });
});

// POST /petugas
router.post('/', (req, res) => {
  const { nama, jabatan, no_hp } = req.body;
  if (!nama || !jabatan) {
    return res.status(400).json({ message: 'nama dan jabatan wajib diisi' });
  }
  db.query(
    'INSERT INTO petugas (nama, jabatan, no_hp) VALUES (?, ?, ?)',
    [nama, jabatan, no_hp || null],
    (error, result) => {
      if (error) return handleError(res, error);
      res.status(201).json({ message: 'Adding petugas Successfully', id: result.insertId });
    }
  );
});

// PUT /petugas/:id  (kolom yang tidak dikirim tidak diubah)
router.put('/:id', (req, res) => {
  const { nama, jabatan, no_hp } = req.body;
  db.query(
    'UPDATE petugas SET nama = COALESCE(?, nama), jabatan = COALESCE(?, jabatan), no_hp = COALESCE(?, no_hp) WHERE id = ?',
    [nama, jabatan, no_hp, req.params.id],
    (error, result) => {
      if (error) return handleError(res, error);
      if (result.affectedRows === 0) {
        return res.status(404).json({ message: 'Petugas not found' });
      }
      res.json({ message: 'Updating petugas Successfully' });
    }
  );
});

// DELETE /petugas/:id  (ditolak 409 bila sudah tercatat di setoran/pengeluaran)
router.delete('/:id', (req, res) => {
  db.query('DELETE FROM petugas WHERE id = ?', [req.params.id], (error, result) => {
    if (error) return handleError(res, error);
    if (result.affectedRows === 0) {
      return res.status(404).json({ message: 'Petugas not found' });
    }
    res.json({ message: 'Deleting petugas Successfully' });
  });
});

module.exports = router;
