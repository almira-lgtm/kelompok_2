const express = require('express');
const router = express.Router();
const db = require('../root/db');
const handleError = require('../utils/handleError');

// GET /pengeluaran  (cari: ?keperluan=lampu)
router.get('/', (req, res) => {
  let sql = `
    SELECT e.id, e.petugas_id, pt.nama AS dicatat_oleh, e.tanggal, e.keperluan, e.jumlah
    FROM pengeluaran e
    INNER JOIN petugas pt ON pt.id = e.petugas_id`;
  const params = [];

  if (req.query.keperluan) {
    sql += ' WHERE e.keperluan LIKE ?';
    params.push(`%${req.query.keperluan}%`);
  }
  sql += ' ORDER BY e.tanggal, e.id';

  db.query(sql, params, (error, results) => {
    if (error) return handleError(res, error);
    res.json(results);
  });
});

// GET /pengeluaran/:id
router.get('/:id', (req, res) => {
  db.query('SELECT * FROM pengeluaran WHERE id = ?', [req.params.id], (error, results) => {
    if (error) return handleError(res, error);
    if (results.length === 0) {
      return res.status(404).json({ message: 'Pengeluaran not found' });
    }
    res.json(results[0]);
  });
});

// POST /pengeluaran  (trigger menolak bila saldo kas tidak cukup)
router.post('/', (req, res) => {
  const { petugas_id, tanggal, keperluan, jumlah } = req.body;
  if (!petugas_id || !tanggal || !keperluan || !jumlah) {
    return res.status(400).json({
      message: 'petugas_id, tanggal, keperluan, dan jumlah wajib diisi',
    });
  }
  db.query(
    'INSERT INTO pengeluaran (petugas_id, tanggal, keperluan, jumlah) VALUES (?, ?, ?, ?)',
    [petugas_id, tanggal, keperluan, jumlah],
    (error, result) => {
      if (error) return handleError(res, error);
      res.status(201).json({ message: 'Adding pengeluaran Successfully', id: result.insertId });
    }
  );
});

// PUT /pengeluaran/:id
router.put('/:id', (req, res) => {
  const { petugas_id, tanggal, keperluan, jumlah } = req.body;
  db.query(
    `UPDATE pengeluaran
     SET petugas_id = COALESCE(?, petugas_id), tanggal = COALESCE(?, tanggal),
         keperluan = COALESCE(?, keperluan), jumlah = COALESCE(?, jumlah)
     WHERE id = ?`,
    [petugas_id, tanggal, keperluan, jumlah, req.params.id],
    (error, result) => {
      if (error) return handleError(res, error);
      if (result.affectedRows === 0) {
        return res.status(404).json({ message: 'Pengeluaran not found' });
      }
      res.json({ message: 'Updating pengeluaran Successfully' });
    }
  );
});

// DELETE /pengeluaran/:id
router.delete('/:id', (req, res) => {
  db.query('DELETE FROM pengeluaran WHERE id = ?', [req.params.id], (error, result) => {
    if (error) return handleError(res, error);
    if (result.affectedRows === 0) {
      return res.status(404).json({ message: 'Pengeluaran not found' });
    }
    res.json({ message: 'Deleting pengeluaran Successfully' });
  });
});

module.exports = router;
