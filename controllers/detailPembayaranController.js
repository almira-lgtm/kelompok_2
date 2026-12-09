const express = require('express');
const router = express.Router();
const db = require('../root/db');
const handleError = require('../utils/handleError');

// GET /detail-pembayaran  (cari: ?tanggal=2026-11-02)
router.get('/', (req, res) => {
  let sql = `
    SELECT d.id, d.pembayaran_id, w.nama AS warga, p.periode,
           d.petugas_id, pt.nama AS diterima_oleh, d.tanggal, d.jumlah
    FROM detail_pembayaran d
    INNER JOIN pembayaran p ON p.id = d.pembayaran_id
    INNER JOIN warga w ON w.no_kk = p.no_kk
    INNER JOIN petugas pt ON pt.id = d.petugas_id`;
  const params = [];

  if (req.query.tanggal) {
    sql += ' WHERE d.tanggal = ?';
    params.push(req.query.tanggal);
  }
  sql += ' ORDER BY d.tanggal, d.id';

  db.query(sql, params, (error, results) => {
    if (error) return handleError(res, error);
    res.json(results);
  });
});

// GET /detail-pembayaran/:id
router.get('/:id', (req, res) => {
  db.query('SELECT * FROM detail_pembayaran WHERE id = ?', [req.params.id], (error, results) => {
    if (error) return handleError(res, error);
    if (results.length === 0) {
      return res.status(404).json({ message: 'Setoran not found' });
    }
    res.json(results[0]);
  });
});

// POST /detail-pembayaran  (trigger menolak bila melebihi sisa tagihan)
router.post('/', (req, res) => {
  const { pembayaran_id, petugas_id, tanggal, jumlah } = req.body;
  if (!pembayaran_id || !petugas_id || !tanggal || !jumlah) {
    return res.status(400).json({
      message: 'pembayaran_id, petugas_id, tanggal, dan jumlah wajib diisi',
    });
  }
  db.query(
    'INSERT INTO detail_pembayaran (pembayaran_id, petugas_id, tanggal, jumlah) VALUES (?, ?, ?, ?)',
    [pembayaran_id, petugas_id, tanggal, jumlah],
    (error, result) => {
      if (error) return handleError(res, error);
      res.status(201).json({ message: 'Adding setoran Successfully', id: result.insertId });
    }
  );
});

// PUT /detail-pembayaran/:id
router.put('/:id', (req, res) => {
  const { pembayaran_id, petugas_id, tanggal, jumlah } = req.body;
  db.query(
    `UPDATE detail_pembayaran
     SET pembayaran_id = COALESCE(?, pembayaran_id), petugas_id = COALESCE(?, petugas_id),
         tanggal = COALESCE(?, tanggal), jumlah = COALESCE(?, jumlah)
     WHERE id = ?`,
    [pembayaran_id, petugas_id, tanggal, jumlah, req.params.id],
    (error, result) => {
      if (error) return handleError(res, error);
      if (result.affectedRows === 0) {
        return res.status(404).json({ message: 'Setoran not found' });
      }
      res.json({ message: 'Updating setoran Successfully' });
    }
  );
});

// DELETE /detail-pembayaran/:id  (trigger menolak bila saldo jadi minus)
router.delete('/:id', (req, res) => {
  db.query('DELETE FROM detail_pembayaran WHERE id = ?', [req.params.id], (error, result) => {
    if (error) return handleError(res, error);
    if (result.affectedRows === 0) {
      return res.status(404).json({ message: 'Setoran not found' });
    }
    res.json({ message: 'Deleting setoran Successfully' });
  });
});

module.exports = router;
