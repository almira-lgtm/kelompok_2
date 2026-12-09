// Mengubah error database menjadi respons dengan status yang tepat
module.exports = function handleError(res, error) {
  // Pesan dari TRIGGER (SIGNAL SQLSTATE '45000') diteruskan apa adanya
  if (error.sqlState === '45000') {
    return res.status(400).json({ message: error.sqlMessage });
  }
  // CHECK constraint gagal (MariaDB 4025 / MySQL 8 3819)
  if (error.errno === 4025 || error.errno === 3819) {
    return res.status(400).json({
      message: 'Data melanggar aturan (jumlah/nominal harus > 0, periode YYYY-MM)',
    });
  }
  switch (error.code) {
    case 'ER_DUP_ENTRY':
      return res.status(409).json({ message: 'Data duplikat (sudah ada)' });
    case 'ER_NO_REFERENCED_ROW_2':
      return res.status(400).json({
        message: 'Data referensi tidak ditemukan (cek no_kk / pembayaran_id / petugas_id)',
      });
    case 'ER_ROW_IS_REFERENCED_2':
      return res.status(409).json({
        message: 'Data tidak bisa dihapus karena masih dipakai data lain',
      });
    case 'ER_DATA_TOO_LONG':
      return res.status(400).json({ message: 'Data terlalu panjang' });
  }
  console.error('Error:', error);
  res.status(500).json({ message: 'Internal Server Error' });
};
