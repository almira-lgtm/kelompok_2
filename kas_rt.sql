-- =====================================================
-- DATABASE KAS RT - KELOMPOK 2 CHERNOBYL
-- Alur: setiap warga (per KK) membayar iuran kas Rp20.000 per bulan,
-- boleh dicicil. Uang kas dipakai sesuai kebutuhan RT; setiap
-- pengeluaran dicatat oleh bendahara.
-- =====================================================

DROP DATABASE IF EXISTS kas_rt;

CREATE DATABASE kas_rt
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_general_ci;

USE kas_rt;

-- =====================================================
-- 1. TABEL
-- =====================================================

CREATE TABLE warga (
  no_kk VARCHAR(16) NOT NULL,
  nama VARCHAR(100) NOT NULL,
  CONSTRAINT pk_warga PRIMARY KEY (no_kk)
) ENGINE=InnoDB;

CREATE TABLE petugas (
  id INT NOT NULL AUTO_INCREMENT,
  nama VARCHAR(100) NOT NULL,
  jabatan VARCHAR(50) NOT NULL,
  no_hp VARCHAR(20),
  CONSTRAINT pk_petugas PRIMARY KEY (id)
) ENGINE=InnoDB;

-- PEMBAYARAN berfungsi sebagai TAGIHAN:
-- satu baris = kewajiban bayar kas satu warga untuk satu bulan.
-- Uang yang benar-benar dibayarkan dicatat di detail_pembayaran.
-- nominal tetap disimpan per tagihan (saat ini Rp20.000) agar tagihan
-- lama tidak berubah kalau besar iuran dinaikkan di kemudian hari.
-- Tidak ada kolom status: status dihitung dari total setoran.
-- periode memakai CHAR(7) format 'YYYY-MM' karena yang dibutuhkan hanya
-- bulan dan tahun; format ini tetap terurut benar saat di-ORDER BY,
-- dan CHECK di bawah memastikan formatnya selalu valid.
CREATE TABLE pembayaran (
  id INT NOT NULL AUTO_INCREMENT,
  no_kk VARCHAR(16) NOT NULL,
  periode CHAR(7) NOT NULL COMMENT 'format YYYY-MM, contoh 2026-11',
  nominal INT NOT NULL DEFAULT 20000,
  CONSTRAINT pk_pembayaran PRIMARY KEY (id),
  CONSTRAINT uq_pembayaran_tagihan UNIQUE (no_kk, periode),
  CONSTRAINT ck_pembayaran_nominal CHECK (nominal > 0),
  CONSTRAINT ck_pembayaran_periode CHECK (periode REGEXP '^[0-9]{4}-(0[1-9]|1[0-2])$'),
  CONSTRAINT fk_pembayaran_warga
    FOREIGN KEY (no_kk) REFERENCES warga (no_kk)
    ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

-- DETAIL_PEMBAYARAN: satu baris = satu kali setor (bisa dicicil).
-- Petugas dicatat per setoran, karena tiap setoran
-- bisa diterima petugas yang berbeda.
-- ON DELETE RESTRICT: tagihan yang sudah ada setorannya tidak bisa
-- dihapus, agar bukti uang yang sudah diterima tidak ikut hilang.
CREATE TABLE detail_pembayaran (
  id INT NOT NULL AUTO_INCREMENT,
  pembayaran_id INT NOT NULL,
  petugas_id INT NOT NULL,
  tanggal DATE NOT NULL,
  jumlah INT NOT NULL,
  CONSTRAINT pk_detail_pembayaran PRIMARY KEY (id),
  CONSTRAINT ck_detail_jumlah CHECK (jumlah > 0),
  CONSTRAINT fk_detail_pembayaran
    FOREIGN KEY (pembayaran_id) REFERENCES pembayaran (id)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_detail_petugas
    FOREIGN KEY (petugas_id) REFERENCES petugas (id)
    ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

-- PENGELUARAN: satu baris = satu kali uang kas dipakai.
-- Alokasi tidak ditentukan di awal; dicatat oleh bendahara
-- saat pengeluaran terjadi, beserta keperluannya.
CREATE TABLE pengeluaran (
  id INT NOT NULL AUTO_INCREMENT,
  petugas_id INT NOT NULL,
  tanggal DATE NOT NULL,
  keperluan VARCHAR(100) NOT NULL,
  jumlah INT NOT NULL,
  CONSTRAINT pk_pengeluaran PRIMARY KEY (id),
  CONSTRAINT ck_pengeluaran_jumlah CHECK (jumlah > 0),
  CONSTRAINT fk_pengeluaran_petugas
    FOREIGN KEY (petugas_id) REFERENCES petugas (id)
    ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

CREATE TABLE pengguna (
  id INT AUTO_INCREMENT PRIMARY KEY,
  username VARCHAR(50) NOT NULL UNIQUE,
  password VARCHAR(255) NOT NULL,
  jabatan VARCHAR(100) NOT NULL
);
INSERT INTO pengguna (username, password, jabatan) VALUES
  ('almira', '123', 'Bendahara'),
  ('jildan', '456', 'Bendahara 2');

-- =====================================================
-- 2. VIEW SALDO KAS
-- Saldo tidak disimpan sebagai kolom, tetapi dihitung langsung dari
-- transaksi, sehingga selalu cocok dengan uang masuk dan keluar.
-- Cukup jalankan: SELECT * FROM v_saldo_kas;
-- =====================================================

CREATE VIEW v_saldo_kas AS
SELECT
  (SELECT COALESCE(SUM(jumlah), 0) FROM detail_pembayaran) AS total_masuk,
  (SELECT COALESCE(SUM(jumlah), 0) FROM pengeluaran)       AS total_keluar,
  (SELECT COALESCE(SUM(jumlah), 0) FROM detail_pembayaran)
  - (SELECT COALESCE(SUM(jumlah), 0) FROM pengeluaran)     AS saldo;

-- =====================================================
-- 3. TRIGGER (pemeriksaan otomatis sebelum data disimpan)
-- Menjaga dua aturan, baik saat data ditambah, diubah, maupun dihapus:
--   Aturan 1: total setoran tidak boleh melebihi nominal tagihan.
--   Aturan 2: saldo kas tidak boleh menjadi minus.
-- =====================================================

DELIMITER //

-- ---------- Aturan 1: setoran tidak boleh melebihi tagihan ----------

-- Saat setoran baru dicatat
CREATE TRIGGER cek_setoran_insert
BEFORE INSERT ON detail_pembayaran
FOR EACH ROW
BEGIN
  DECLARE sudah_bayar INT;
  DECLARE tagihan INT;

  SELECT COALESCE(SUM(jumlah), 0) INTO sudah_bayar
  FROM detail_pembayaran
  WHERE pembayaran_id = NEW.pembayaran_id;

  SELECT nominal INTO tagihan
  FROM pembayaran
  WHERE id = NEW.pembayaran_id;

  IF sudah_bayar + NEW.jumlah > tagihan THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Setoran melebihi sisa tagihan';
  END IF;
END //

-- Saat setoran lama diubah (juga menjaga aturan 2)
CREATE TRIGGER cek_setoran_update
BEFORE UPDATE ON detail_pembayaran
FOR EACH ROW
BEGIN
  DECLARE sudah_bayar INT;
  DECLARE tagihan INT;
  DECLARE saldo_sekarang INT;

  -- total setoran lain untuk tagihan ini, selain baris yang diubah
  SELECT COALESCE(SUM(jumlah), 0) INTO sudah_bayar
  FROM detail_pembayaran
  WHERE pembayaran_id = NEW.pembayaran_id AND id <> OLD.id;

  SELECT nominal INTO tagihan
  FROM pembayaran
  WHERE id = NEW.pembayaran_id;

  IF sudah_bayar + NEW.jumlah > tagihan THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Setoran melebihi sisa tagihan';
  END IF;

  -- mengecilkan setoran tidak boleh membuat saldo minus
  SELECT saldo INTO saldo_sekarang FROM v_saldo_kas;
  IF saldo_sekarang - OLD.jumlah + NEW.jumlah < 0 THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Saldo kas akan menjadi minus';
  END IF;
END //

-- Saat nominal tagihan diubah: tidak boleh lebih kecil dari yang sudah dibayar
CREATE TRIGGER cek_nominal_update
BEFORE UPDATE ON pembayaran
FOR EACH ROW
BEGIN
  DECLARE sudah_bayar INT;

  SELECT COALESCE(SUM(jumlah), 0) INTO sudah_bayar
  FROM detail_pembayaran
  WHERE pembayaran_id = OLD.id;

  IF NEW.nominal < sudah_bayar THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Nominal lebih kecil dari jumlah yang sudah dibayar';
  END IF;
END //

-- ---------- Aturan 2: saldo kas tidak boleh minus ----------

-- Saat setoran dihapus (misalnya koreksi salah input)
CREATE TRIGGER cek_setoran_delete
BEFORE DELETE ON detail_pembayaran
FOR EACH ROW
BEGIN
  DECLARE saldo_sekarang INT;

  SELECT saldo INTO saldo_sekarang FROM v_saldo_kas;
  IF saldo_sekarang - OLD.jumlah < 0 THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Saldo kas akan menjadi minus';
  END IF;
END //

-- Saat pengeluaran baru dicatat
CREATE TRIGGER cek_pengeluaran_insert
BEFORE INSERT ON pengeluaran
FOR EACH ROW
BEGIN
  DECLARE saldo_sekarang INT;

  SELECT saldo INTO saldo_sekarang FROM v_saldo_kas;
  IF NEW.jumlah > saldo_sekarang THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Saldo kas tidak cukup';
  END IF;
END //

-- Saat pengeluaran lama diubah
CREATE TRIGGER cek_pengeluaran_update
BEFORE UPDATE ON pengeluaran
FOR EACH ROW
BEGIN
  DECLARE saldo_sekarang INT;

  SELECT saldo INTO saldo_sekarang FROM v_saldo_kas;
  IF saldo_sekarang + OLD.jumlah - NEW.jumlah < 0 THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Saldo kas tidak cukup';
  END IF;
END //

DELIMITER ;

-- =====================================================
-- 4. DATA CONTOH
-- =====================================================

INSERT INTO warga (no_kk, nama) VALUES
  ('3201010101010001', 'Pak Budi'),
  ('3201010101010002', 'Bu Siti'),
  ('3201010101010003', 'Pak Joko'),
  ('3201010101010004', 'Bu Rina');

INSERT INTO petugas (nama, jabatan, no_hp) VALUES
  ('Almira', 'Bendahara', '081234567890'),
  ('Jildan', 'Sekretaris', '081234567891');

-- Tagihan kas
INSERT INTO pembayaran (no_kk, periode, nominal) VALUES
  ('3201010101010001', '2026-11', 20000),  -- id 1  Pak Budi, Nov
  ('3201010101010002', '2026-11', 20000),  -- id 2  Bu Siti, Nov
  ('3201010101010003', '2026-11', 20000),  -- id 3  Pak Joko, Nov
  ('3201010101010004', '2026-11', 20000),  -- id 4  Bu Rina, Nov (belum ada setoran)
  ('3201010101010001', '2026-12', 20000);  -- id 5  Pak Budi, Des

-- Setoran. Bu Siti (id 2) mencicil 2 kali, diterima petugas berbeda.
INSERT INTO detail_pembayaran (pembayaran_id, petugas_id, tanggal, jumlah) VALUES
  (1, 1, '2026-11-02', 20000),
  (2, 1, '2026-11-02', 10000),
  (2, 2, '2026-11-09', 10000),
  (3, 1, '2026-11-10', 5000),
  (5, 2, '2026-12-01', 20000);

-- Pengeluaran kas, dicatat oleh bendahara (Almira)
INSERT INTO pengeluaran (petugas_id, tanggal, keperluan, jumlah) VALUES
  (1, '2026-11-20', 'Ganti lampu jalan gang 2', 25000),
  (1, '2026-11-28', 'Konsumsi rapat RT', 15000);

-- =====================================================
-- 5. QUERY PENGUJIAN (memakai INNER JOIN)
-- Catatan: INNER JOIN ke detail_pembayaran hanya menghasilkan tagihan
-- yang sudah punya setoran. Agar tagihan yang belum dibayar sama sekali
-- tetap tampil di rekap (a) dan (f), hasilnya digabung (UNION ALL)
-- dengan tagihan yang id-nya tidak ada di detail_pembayaran.
-- =====================================================

-- a. Rekap tiap tagihan: total bayar, kekurangan, status
SELECT p.id, w.no_kk, w.nama AS warga, p.periode, p.nominal,
       SUM(d.jumlah) AS total_bayar,
       p.nominal - SUM(d.jumlah) AS kekurangan,
       CASE
         WHEN SUM(d.jumlah) >= p.nominal THEN 'lunas'
         ELSE 'cicil'
       END AS status
FROM pembayaran p
INNER JOIN warga w              ON w.no_kk = p.no_kk
INNER JOIN detail_pembayaran d  ON d.pembayaran_id = p.id
GROUP BY p.id, w.no_kk, w.nama, p.periode, p.nominal
UNION ALL
SELECT p.id, w.no_kk, w.nama, p.periode, p.nominal,
       0, p.nominal, 'belum bayar'
FROM pembayaran p
INNER JOIN warga w ON w.no_kk = p.no_kk
WHERE p.id NOT IN (SELECT pembayaran_id FROM detail_pembayaran)
ORDER BY id;

-- b. Riwayat setiap setoran (siapa yang menerima)
SELECT p.id AS id_pembayaran, w.nama AS warga, p.periode,
       d.tanggal, d.jumlah, pt.nama AS diterima_oleh
FROM pembayaran p
INNER JOIN warga w              ON w.no_kk = p.no_kk
INNER JOIN detail_pembayaran d  ON d.pembayaran_id = p.id
INNER JOIN petugas pt           ON pt.id = d.petugas_id
ORDER BY p.id, d.tanggal;

-- c. Cari warga berdasarkan nama
SELECT * FROM warga WHERE nama LIKE '%budi%';

-- d. Cari setoran berdasarkan tanggal
SELECT w.nama, p.periode, d.jumlah, d.tanggal
FROM pembayaran p
INNER JOIN warga w              ON w.no_kk = p.no_kk
INNER JOIN detail_pembayaran d  ON d.pembayaran_id = p.id
WHERE d.tanggal = '2026-11-02';

-- e. Tagihan yang belum lunas (termasuk yang belum dibayar sama sekali)
SELECT w.nama, p.periode, p.nominal,
       SUM(d.jumlah) AS total_bayar,
       p.nominal - SUM(d.jumlah) AS kekurangan
FROM pembayaran p
INNER JOIN warga w              ON w.no_kk = p.no_kk
INNER JOIN detail_pembayaran d  ON d.pembayaran_id = p.id
GROUP BY p.id, w.nama, p.periode, p.nominal
HAVING SUM(d.jumlah) < p.nominal
UNION ALL
SELECT w.nama, p.periode, p.nominal, 0, p.nominal
FROM pembayaran p
INNER JOIN warga w ON w.no_kk = p.no_kk
WHERE p.id NOT IN (SELECT pembayaran_id FROM detail_pembayaran);

-- f. Tagihan yang belum ada setoran sama sekali
SELECT p.id, w.nama AS warga, p.periode, p.nominal
FROM pembayaran p
INNER JOIN warga w ON w.no_kk = p.no_kk
WHERE p.id NOT IN (SELECT pembayaran_id FROM detail_pembayaran);

-- g. Jumlah setoran yang diterima tiap petugas
SELECT pt.nama AS petugas, pt.jabatan,
       COUNT(d.id) AS jumlah_setoran, SUM(d.jumlah) AS total_diterima
FROM detail_pembayaran d
INNER JOIN petugas pt ON pt.id = d.petugas_id
GROUP BY pt.id, pt.nama, pt.jabatan;

-- h. Daftar pengeluaran kas beserta pencatatnya
SELECT e.tanggal, e.keperluan, e.jumlah,
       pt.nama AS dicatat_oleh, pt.jabatan
FROM pengeluaran e
INNER JOIN petugas pt ON pt.id = e.petugas_id
ORDER BY e.tanggal;

-- =====================================================
-- 6. DEMO SALDO OTOMATIS
-- =====================================================

-- i. Saldo awal: masuk 65.000 - keluar 40.000 = 25.000
SELECT * FROM v_saldo_kas;

-- j. Bendahara mencatat pengeluaran baru Rp10.000
INSERT INTO pengeluaran (petugas_id, tanggal, keperluan, jumlah)
VALUES (1, '2026-12-05', 'Beli kantong sampah', 10000);

-- Saldo langsung berkurang menjadi 15.000
SELECT * FROM v_saldo_kas;

-- k. Pak Joko mencicil lagi Rp10.000 untuk tagihan NOVEMBER (id 3),
--    tetapi uangnya baru diterima bulan DESEMBER
INSERT INTO detail_pembayaran (pembayaran_id, petugas_id, tanggal, jumlah)
VALUES (3, 2, '2026-12-02', 10000);

-- Saldo langsung bertambah menjadi 25.000
SELECT * FROM v_saldo_kas;

-- =====================================================
-- 7. DUA JENIS LAPORAN BULANAN
-- Setoran Pak Joko di atas adalah iuran November yang dibayar
-- bulan Desember, sehingga kedua laporan berikut berbeda hasilnya.
-- =====================================================

-- l. Iuran terkumpul per BULAN TAGIHAN (periode)
--    Menjawab: "iuran bulan November sudah terkumpul berapa?"
--    Dipakai untuk mengecek kepatuhan warga membayar.
SELECT p.periode, SUM(d.jumlah) AS iuran_terkumpul
FROM pembayaran p
INNER JOIN detail_pembayaran d ON d.pembayaran_id = p.id
GROUP BY p.periode
ORDER BY p.periode;

-- m. Arus kas per BULAN UANG DITERIMA / DIKELUARKAN (tanggal)
--    Menjawab: "uang yang benar-benar masuk dan keluar bulan ini berapa?"
--    Dipakai untuk laporan keuangan dan dibandingkan dengan pengeluaran.
SELECT bulan,
       SUM(masuk)              AS kas_masuk,
       SUM(keluar)             AS kas_keluar,
       SUM(masuk) - SUM(keluar) AS selisih
FROM (
  SELECT DATE_FORMAT(tanggal, '%Y-%m') AS bulan, jumlah AS masuk, 0 AS keluar
  FROM detail_pembayaran
  UNION ALL
  SELECT DATE_FORMAT(tanggal, '%Y-%m'), 0, jumlah
  FROM pengeluaran
) arus
GROUP BY bulan
ORDER BY bulan;

-- =====================================================
-- 8. MEMBUAT TAGIHAN BULANAN UNTUK SEMUA WARGA SEKALIGUS
-- NOT EXISTS: warga yang sudah punya tagihan di bulan itu dilewati.
-- Nominal otomatis Rp20.000 (DEFAULT).
-- =====================================================

-- n. Buat tagihan Januari 2027 untuk semua warga
INSERT INTO pembayaran (no_kk, periode)
SELECT w.no_kk, '2027-01'
FROM warga w
WHERE NOT EXISTS (
  SELECT 1 FROM pembayaran p
  WHERE p.no_kk = w.no_kk AND p.periode = '2027-01'
);

SELECT p.id, w.nama, p.periode, p.nominal
FROM pembayaran p
INNER JOIN warga w ON w.no_kk = p.no_kk
WHERE p.periode = '2027-01';

-- =====================================================
-- 9. MENGHAPUS TAGIHAN YANG SALAH INPUT
-- Tagihan hanya bisa dihapus kalau belum ada setorannya.
-- Tagihan yang sudah dibayar akan ditolak (lihat bagian 10).
-- =====================================================

-- o. Tagihan Bu Rina Desember terlanjur dibuat dua kali? Tidak bisa,
--    karena UNIQUE. Contoh di sini: tagihan dibuat lalu dibatalkan.
INSERT INTO pembayaran (no_kk, periode)
VALUES ('3201010101010004', '2026-12');
SET @id_salah = LAST_INSERT_ID();

-- Belum ada setoran, jadi boleh dihapus
DELETE FROM pembayaran WHERE id = @id_salah;

-- Hasil kosong: tagihan sudah terhapus
SELECT * FROM pembayaran WHERE id = @id_salah;

-- =====================================================
-- 10. CONTOH DATA YANG AKAN DITOLAK
-- Hapus tanda komentar satu per satu untuk mencoba.
-- =====================================================

-- Ditolak CHECK: jumlah tidak boleh <= 0
-- INSERT INTO detail_pembayaran (pembayaran_id, petugas_id, tanggal, jumlah)
-- VALUES (3, 1, '2026-12-10', -5000);

-- Ditolak CHECK: bulan 13 tidak valid
-- INSERT INTO pembayaran (no_kk, periode) VALUES ('3201010101010002', '2026-13');

-- Ditolak UNIQUE: Pak Budi sudah punya tagihan November
-- INSERT INTO pembayaran (no_kk, periode) VALUES ('3201010101010001', '2026-11');

-- Ditolak FOREIGN KEY (RESTRICT): tagihan Pak Budi November sudah dibayar
-- DELETE FROM pembayaran WHERE id = 1;

-- Ditolak TRIGGER: Pak Joko sudah bayar 15.000 dari 20.000,
-- setoran 10.000 membuat totalnya 25.000
-- INSERT INTO detail_pembayaran (pembayaran_id, petugas_id, tanggal, jumlah)
-- VALUES (3, 1, '2026-12-10', 10000);

-- Ditolak TRIGGER: setoran lama diubah jadi 30.000 (tagihan 20.000)
-- UPDATE detail_pembayaran SET jumlah = 30000 WHERE id = 1;

-- Ditolak TRIGGER: nominal diturunkan di bawah yang sudah dibayar
-- UPDATE pembayaran SET nominal = 10000 WHERE id = 1;

-- Ditolak TRIGGER: saldo kas hanya 25.000
-- INSERT INTO pengeluaran (petugas_id, tanggal, keperluan, jumlah)
-- VALUES (1, '2026-12-10', 'Perbaikan pos ronda', 100000);

-- Ditolak TRIGGER: pengeluaran lama diubah jadi 100.000
-- UPDATE pengeluaran SET jumlah = 100000 WHERE id = 1;
