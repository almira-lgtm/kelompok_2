const express = require('express');
const router = express.Router();
const db = require('../root/db');
const handleError = require('../utils/handleError');

// Query rekap tagihan: total_bayar, kekurangan, dan status dihitung dari SUM setoran
const REKAP = `
  SELECT p.id, p.no_kk, w.nama AS warga, p.periode, p.nominal,
         CAST(COALESCE(SUM(d.jumlah), 0) AS SIGNED) AS total_bayar,
         CAST(p.nominal - COALESCE(SUM(d.jumlah), 0) AS SIGNED) AS kekurangan,
         CASE WHEN COALESCE(SUM(d.jumlah), 0) >= p.nominal
              THEN 'lunas' ELSE 'belum lunas' END AS status
  FROM pembayaran p
  INNER JOIN warga w ON w.no_kk = p.no_kk
  LEFT JOIN detail_pembayaran d ON d.pembayaran_id = p.id`;
const GROUP = ' GROUP BY p.id, p.no_kk, w.nama, p.periode, p.nominal';

// GET /pembayaran  (filter: ?no_kk=  ?periode=2026-11  ?status=lunas)
router.get('/', (req, res) => {
  let sql = REKAP;
  const kondisi = [];
  const params = [];

  if (req.query.no_kk) {
    kondisi.push('p.no_kk = ?');
    params.push(req.query.no_kk);
  }
  if (req.query.periode) {
    kondisi.push('p.periode = ?');
    params.push(req.query.periode);
  }
  if (kondisi.length > 0) sql += ' WHERE ' + kondisi.join(' AND ');
  sql += GROUP;

  if (req.query.status === 'lunas') {
    sql += ' HAVING COALESCE(SUM(d.jumlah), 0) >= p.nominal';
  } else if (req.query.status === 'belum lunas') {
    sql += ' HAVING COALESCE(SUM(d.jumlah), 0) < p.nominal';
  }
  sql += ' ORDER BY p.id';

  db.query(sql, params, (error, results) => {
    if (error) return handleError(res, error);
    res.json(results);
  });
});

// GET /pembayaran/:id  (rekap + riwayat setoran dan petugas penerima)
router.get('/:id', (req, res) => {
  const id = req.params.id;
  db.query(REKAP + ' WHERE p.id = ?' + GROUP, [id], (error, rekap) => {
    if (error) return handleError(res, error);
    if (rekap.length === 0) {
      return res.status(404).json({ message: 'Pembayaran not found' });
    }
    db.query(
      `SELECT d.id, d.tanggal, d.jumlah, pt.nama AS diterima_oleh
       FROM detail_pembayaran d
       INNER JOIN petugas pt ON pt.id = d.petugas_id
       WHERE d.pembayaran_id = ?
       ORDER BY d.tanggal, d.id`,
      [id],
      (error2, setoran) => {
        if (error2) return handleError(res, error2);
        res.json({ ...rekap[0], setoran });
      }
    );
  });
});

// POST /pembayaran  (nominal opsional, bawaan 20000)
router.post('/', (req, res) => {
  const { no_kk, periode } = req.body;
  const nominal = req.body.nominal || 20000;
  if (!no_kk || !periode) {
    return res.status(400).json({ message: 'no_kk dan periode wajib diisi' });
  }
  db.query(
    'INSERT INTO pembayaran (no_kk, periode, nominal) VALUES (?, ?, ?)',
    [no_kk, periode, nominal],
    (error, result) => {
      if (error) return handleError(res, error);
      res.status(201).json({ message: 'Adding pembayaran Successfully', id: result.insertId });
    }
  );
});

// PUT /pembayaran/:id
router.put('/:id', (req, res) => {
  const { no_kk, periode, nominal } = req.body;
  db.query(
    'UPDATE pembayaran SET no_kk = COALESCE(?, no_kk), periode = COALESCE(?, periode), nominal = COALESCE(?, nominal) WHERE id = ?',
    [no_kk, periode, nominal, req.params.id],
    (error, result) => {
      if (error) return handleError(res, error);
      if (result.affectedRows === 0) {
        return res.status(404).json({ message: 'Pembayaran not found' });
      }
      res.json({ message: 'Updating pembayaran Successfully' });
    }
  );
});

// DELETE /pembayaran/:id  (ditolak 409 bila sudah ada setoran)
router.delete('/:id', (req, res) => {
  db.query('DELETE FROM pembayaran WHERE id = ?', [req.params.id], (error, result) => {
    if (error) return handleError(res, error);
    if (result.affectedRows === 0) {
      return res.status(404).json({ message: 'Pembayaran not found' });
    }
    res.json({ message: 'Deleting pembayaran Successfully' });
  });
});

module.exports = router;
