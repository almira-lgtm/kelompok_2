-- phpMyAdmin SQL Dump
-- version 5.2.1
-- https://www.phpmyadmin.net/
--
-- Host: 127.0.0.1
-- Generation Time: Dec 02, 2026 at 05:52 AM
-- Server version: 10.4.32-MariaDB
-- PHP Version: 8.2.12

SET SQL_MODE = "NO_AUTO_VALUE_ON_ZERO";
START TRANSACTION;
SET time_zone = "+00:00";


/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
/*!40101 SET NAMES utf8mb4 */;

--
-- Database: `kas_rt`
--

-- --------------------------------------------------------

--
-- Table structure for table `iuran`
--

CREATE TABLE `iuran` (
  `id` int(11) NOT NULL,
  `periode` varchar(30) NOT NULL,
  `nominal` int(11) NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Dumping data for table `iuran`
--

INSERT INTO `iuran` (`id`, `periode`, `nominal`) VALUES
(1, 'November 2026', 20000);

-- --------------------------------------------------------

--
-- Table structure for table `pembayaran`
--

CREATE TABLE `pembayaran` (
  `id` int(11) NOT NULL,
  `no_kk` varchar(16) NOT NULL,
  `iuran_id` int(11) NOT NULL,
  `petugas_id` int(11) NOT NULL,
  `jumlah` int(11) NOT NULL DEFAULT 0,
  `tanggal` date NOT NULL,
  `status` enum('lunas','kurang','belum') NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Dumping data for table `pembayaran`
--

INSERT INTO `pembayaran` (`id`, `no_kk`, `iuran_id`, `petugas_id`, `jumlah`, `tanggal`, `status`) VALUES
(1, '3201010101010001', 1, 1, 20000, '2026-11-02', 'lunas'),
(2, '3201010101010002', 1, 1, 10000, '2026-11-02', 'kurang'),
(3, '3201010101010002', 1, 2, 10000, '2026-11-09', 'lunas'),
(5, '3201010101010003', 1, 1, 5000, '2026-11-10', 'kurang');

-- --------------------------------------------------------

--
-- Table structure for table `petugas`
--

CREATE TABLE `petugas` (
  `id` int(11) NOT NULL,
  `nama` varchar(100) NOT NULL,
  `jabatan` varchar(50) NOT NULL,
  `no_hp` varchar(20) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Dumping data for table `petugas`
--

INSERT INTO `petugas` (`id`, `nama`, `jabatan`, `no_hp`) VALUES
(1, 'Almira', 'Bendahara', '081234567890'),
(2, 'Jildan', 'Sekretaris', '081234567891');

-- --------------------------------------------------------

--
-- Stand-in structure for view `v_rekap`
-- (See below for the actual view)
--
CREATE TABLE `v_rekap` (
`no_kk` varchar(16)
,`nama` varchar(100)
,`iuran_id` int(11)
,`periode` varchar(30)
,`nominal` int(11)
,`total_bayar` decimal(32,0)
,`kekurangan` decimal(33,0)
,`status` varchar(6)
);

-- --------------------------------------------------------

--
-- Table structure for table `warga`
--

CREATE TABLE `warga` (
  `no_kk` varchar(16) NOT NULL,
  `nama` varchar(100) NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Dumping data for table `warga`
--

INSERT INTO `warga` (`no_kk`, `nama`) VALUES
('3201010101010001', 'Pak Budi'),
('3201010101010002', 'Bu Siti'),
('3201010101010003', 'Pak Joko'),
('3201010101010004', 'Bu Rina');

-- --------------------------------------------------------

--
-- Structure for view `v_rekap`
--
DROP TABLE IF EXISTS `v_rekap`;

CREATE ALGORITHM=UNDEFINED DEFINER=`root`@`localhost` SQL SECURITY DEFINER VIEW `v_rekap`  AS SELECT `w`.`no_kk` AS `no_kk`, `w`.`nama` AS `nama`, `i`.`id` AS `iuran_id`, `i`.`periode` AS `periode`, `i`.`nominal` AS `nominal`, coalesce(sum(`p`.`jumlah`),0) AS `total_bayar`, greatest(`i`.`nominal` - coalesce(sum(`p`.`jumlah`),0),0) AS `kekurangan`, CASE WHEN coalesce(sum(`p`.`jumlah`),0) >= `i`.`nominal` THEN 'lunas' WHEN coalesce(sum(`p`.`jumlah`),0) > 0 THEN 'kurang' ELSE 'belum' END AS `status` FROM ((`warga` `w` join `iuran` `i`) left join `pembayaran` `p` on(`p`.`no_kk` = `w`.`no_kk` and `p`.`iuran_id` = `i`.`id`)) GROUP BY `w`.`no_kk`, `w`.`nama`, `i`.`id`, `i`.`periode`, `i`.`nominal` ;

--
-- Indexes for dumped tables
--

--
-- Indexes for table `iuran`
--
ALTER TABLE `iuran`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uq_iuran_periode` (`periode`);

--
-- Indexes for table `pembayaran`
--
ALTER TABLE `pembayaran`
  ADD PRIMARY KEY (`id`),
  ADD KEY `fk_pembayaran_warga` (`no_kk`),
  ADD KEY `fk_pembayaran_iuran` (`iuran_id`),
  ADD KEY `fk_pembayaran_petugas` (`petugas_id`);

--
-- Indexes for table `petugas`
--
ALTER TABLE `petugas`
  ADD PRIMARY KEY (`id`);

--
-- Indexes for table `warga`
--
ALTER TABLE `warga`
  ADD PRIMARY KEY (`no_kk`);

--
-- AUTO_INCREMENT for dumped tables
--

--
-- AUTO_INCREMENT for table `iuran`
--
ALTER TABLE `iuran`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=2;

--
-- AUTO_INCREMENT for table `pembayaran`
--
ALTER TABLE `pembayaran`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=6;

--
-- AUTO_INCREMENT for table `petugas`
--
ALTER TABLE `petugas`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=3;

--
-- Constraints for dumped tables
--

--
-- Constraints for table `pembayaran`
--
ALTER TABLE `pembayaran`
  ADD CONSTRAINT `fk_pembayaran_iuran` FOREIGN KEY (`iuran_id`) REFERENCES `iuran` (`id`) ON UPDATE CASCADE,
  ADD CONSTRAINT `fk_pembayaran_petugas` FOREIGN KEY (`petugas_id`) REFERENCES `petugas` (`id`) ON UPDATE CASCADE,
  ADD CONSTRAINT `fk_pembayaran_warga` FOREIGN KEY (`no_kk`) REFERENCES `warga` (`no_kk`) ON UPDATE CASCADE;
COMMIT;

/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
