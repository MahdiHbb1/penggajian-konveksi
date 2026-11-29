-- Pemilik: Mahdi | Modul 1 | Aturan: 1 sampai 19 (data demo lokal)
-- Data contoh untuk demo presentasi agar seluruh menu (Pekerja, Jadwal, Kasbon,
-- Absensi, Penggajian, Periode, Koreksi, Rekap, Slip, Dashboard) terisi lengkap.
-- TIDAK berisi akun login atau password; buat akun lokal lewat internal/auth/genhash/main.go.
-- Muat setelah database/schema.sql dan database/seed.sql.

USE penggajian_konveksi;

-- 1. Pekerja (3 aktif + 1 nonaktif tanpa hapus permanen)
INSERT INTO pekerja (id, kode, nama, jenis, tanggal_mulai, tanggal_berhenti, aktif) VALUES
  (1, 'P-001', 'Budi Santoso', 'HARIAN',  '2026-01-01', NULL,         TRUE),
  (2, 'P-002', 'Siti Rahayu',  'BULANAN', '2026-11-16', NULL,         TRUE),
  (3, 'P-003', 'Andi Pratama', 'BULANAN', '2026-01-01', NULL,         TRUE),
  (4, 'P-004', 'Dewi Lestari', 'HARIAN',  '2026-01-01', '2026-10-31', FALSE);

-- 2. Riwayat upah (termasuk kenaikan upah tengah bulan pada Andi / Contoh C)
INSERT INTO riwayat_upah (id, pekerja_id, nominal, berlaku_mulai, alasan) VALUES
  (1, 1, 100000,  '2026-01-01', 'Upah awal'),
  (2, 2, 3460000, '2026-11-16', 'Upah awal'),
  (3, 3, 3000000, '2026-01-01', 'Upah awal'),
  (4, 3, 3460000, '2026-11-16', 'Penyesuaian upah tengah bulan'),
  (5, 4, 95000,   '2026-01-01', 'Upah awal');

-- 3. Periode gaji (1 DITUTUP, 1 DIHITUNG, 1 TERBUKA siap demo live)
INSERT INTO periode_gaji (id, tipe, tanggal_mulai, tanggal_selesai, status, ditutup_pada) VALUES
  (1, 'MINGGUAN', '2026-11-02', '2026-11-07', 'DITUTUP',  '2026-11-08 09:00:00'),
  (2, 'BULANAN',  '2026-11-01', '2026-11-30', 'DIHITUNG', NULL),
  (3, 'MINGGUAN', '2026-11-09', '2026-11-14', 'TERBUKA',  NULL);

-- 4. Jadwal shift (Minggu 1, Minggu 2, Bulan 1, dan pekan berjalan 30 Nov - 5 Des 2026)
INSERT INTO jadwal_shift (id, pekerja_id, shift_id, tanggal) VALUES
  -- Minggu 1 (2-7 Nov): Budi 6 hari (Kamis Shift Siang untuk uji lewat tengah malam)
  (1,  1, 1, '2026-11-02'),
  (2,  1, 1, '2026-11-03'),
  (3,  1, 1, '2026-11-04'),
  (4,  1, 2, '2026-11-05'),
  (5,  1, 1, '2026-11-06'),
  (6,  1, 1, '2026-11-07'),
  -- Minggu 2 (9-14 Nov): Budi 5 hari (Sabtu 14 Nov dibiarkan tanpa jam keluar untuk demo)
  (7,  1, 1, '2026-11-09'),
  (8,  1, 1, '2026-11-10'),
  (9,  1, 1, '2026-11-11'),
  (10, 1, 1, '2026-11-12'),
  (11, 1, 1, '2026-11-14'),
  -- Bulan 1 (16 Nov): Siti & Andi
  (12, 2, 1, '2026-11-16'),
  (13, 3, 1, '2026-11-16'),
  -- Pekan berjalan (30 Nov - 5 Des 2026) agar menu Jadwal & Absensi langsung terisi
  (14, 1, 1, '2026-11-30'),
  (15, 1, 1, '2026-12-01'),
  (16, 1, 1, '2026-12-02'),
  (17, 1, 2, '2026-12-03'),
  (18, 1, 1, '2026-12-04'),
  (19, 1, 1, '2026-12-05'),
  (20, 2, 1, '2026-11-30'),
  (21, 2, 1, '2026-12-01'),
  (22, 2, 1, '2026-12-02'),
  (23, 2, 1, '2026-12-03'),
  (24, 2, 1, '2026-12-04'),
  (25, 2, 1, '2026-12-05'),
  (26, 3, 2, '2026-11-30'),
  (27, 3, 2, '2026-12-01'),
  (28, 3, 2, '2026-12-02'),
  (29, 3, 1, '2026-12-03'),
  (30, 3, 1, '2026-12-04'),
  (31, 3, 1, '2026-12-05');

-- 5. Absensi (mencakup kasus tepi 15m telat, 16m telat, 61m lembur, 90m lewat tengah malam, dan 1 belum lengkap)
INSERT INTO absensi (id, jadwal_shift_id, jam_masuk, jam_keluar) VALUES
  (1,  1,  '2026-11-02 07:15:00', '2026-11-02 15:00:00'), -- tepat 15 menit telat (potongan 0)
  (2,  2,  '2026-11-03 07:16:00', '2026-11-03 15:00:00'), -- 16 menit telat (potongan 1 jam = 12.500)
  (3,  3,  '2026-11-04 07:00:00', '2026-11-04 16:01:00'), -- 61 menit lembur (19.166)
  (4,  4,  '2026-11-05 15:00:00', '2026-11-06 00:30:00'), -- Shift Siang lewat tengah malam: 90 menit lembur (31.250)
  (5,  5,  '2026-11-06 07:00:00', '2026-11-06 15:00:00'),
  (6,  6,  '2026-11-07 07:00:00', '2026-11-07 15:00:00'),
  -- Minggu 2 Budi (4 lengkap + 1 belum ada jam keluar untuk demo live)
  (7,  7,  '2026-11-09 07:00:00', '2026-11-09 15:00:00'),
  (8,  8,  '2026-11-10 07:00:00', '2026-11-10 15:00:00'),
  (9,  9,  '2026-11-11 07:18:00', '2026-11-11 15:00:00'),
  (10, 10, '2026-11-12 07:00:00', '2026-11-12 16:30:00'),
  (11, 11, '2026-11-14 07:00:00', NULL),
  -- Bulan 1 Siti (180 menit lembur = 110.000) & Andi (tepat waktu)
  (12, 12, '2026-11-16 07:00:00', '2026-11-16 18:00:00'),
  (13, 13, '2026-11-16 07:00:00', '2026-11-16 15:00:00');

-- 6. Kasbon (1 sudah lunas oleh Minggu 1, 2 masih berjalan)
INSERT INTO kasbon (id, pekerja_id, tanggal, jumlah, sisa, keterangan) VALUES
  (1, 1, '2026-11-02', 100000,  0,       'Pinjaman kebutuhan keluarga'),
  (2, 1, '2026-11-05', 200000,  108626,  'Perbaikan motor'),
  (3, 2, '2026-11-20', 1500000, 1500000, 'Biaya sekolah anak');

-- 7. Slip gaji tersimpan (Minggu 1 DITUTUP + Bulan 1 DIHITUNG, 100% sesuai rumus Modul 4)
INSERT INTO slip_gaji (
  id, periode_id, pekerja_id, upah_pokok, total_lembur, potongan_telat, total_koreksi,
  gaji_bruto, potongan_kasbon, gaji_bersih, hari_kerja_dibayar, hari_kerja_periode, dibuat_pada
) VALUES
  (1, 1, 1, 600000,  50416,  12500, 0, 637916,  191374, 446542,  6,  NULL, '2026-11-07 17:00:00'),
  (2, 2, 2, 1799200, 110000, 0,     0, 1909200, 572760, 1336440, 13, 25,   '2026-11-28 10:00:00'),
  (3, 2, 3, 3239200, 0,      0,     0, 3239200, 0,      3239200, 25, 25,   '2026-11-28 10:00:00');

-- 8. Rincian harian slip
INSERT INTO slip_gaji_detail (
  id, slip_id, absensi_id, tanggal, upah_pokok_hari, upah_per_jam,
  menit_telat, potongan_telat, menit_lembur, upah_lembur
) VALUES
  (1, 1, 1,  '2026-11-02', 100000, 12500, 15, 0,     0,   0),
  (2, 1, 2,  '2026-11-03', 100000, 12500, 16, 12500, 0,   0),
  (3, 1, 3,  '2026-11-04', 100000, 12500, 0,  0,     61,  19166),
  (4, 1, 4,  '2026-11-05', 100000, 12500, 0,  0,     90,  31250),
  (5, 1, 5,  '2026-11-06', 100000, 12500, 0,  0,     0,   0),
  (6, 1, 6,  '2026-11-07', 100000, 12500, 0,  0,     0,   0),
  (7, 2, 12, '2026-11-16', 0,      20000, 0,  0,     180, 110000),
  (8, 3, 13, '2026-11-16', 0,      20000, 0,  0,     0,   0);

-- 9. Potongan kasbon (FIFO dari kasbon tertua)
INSERT INTO potongan_kasbon (id, slip_id, kasbon_id, jumlah) VALUES
  (1, 1, 1, 100000),
  (2, 1, 2, 91374),
  (3, 2, 3, 572760);

-- 10. Koreksi gaji (status Menunggu dari Minggu 1, akan otomatis masuk saat Minggu 2 dihitung)
INSERT INTO koreksi_gaji (id, pekerja_id, periode_asal_id, periode_terapan_id, jumlah, keterangan, dibuat_pada) VALUES
  (1, 1, 1, NULL, 50000, 'Penyesuaian tambahan lembur Minggu 1', '2026-11-08 10:30:00');
