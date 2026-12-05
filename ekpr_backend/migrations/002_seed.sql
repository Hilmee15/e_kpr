-- Banks and products
INSERT INTO banks (nama, alamat) VALUES
  ('Bank BTN',     'Jakarta Pusat'),
  ('Bank BRI',     'Jakarta Pusat'),
  ('Bank Mandiri', 'Jakarta Pusat'),
  ('Bank BCA',     'Jakarta Pusat');

INSERT INTO bank_products (bank_id, nama, bunga, tenor_max) VALUES
  ((SELECT id FROM banks WHERE nama = 'Bank BTN'),     'KPR Gapura Fix 3 Tahun',     8.99, 20),
  ((SELECT id FROM banks WHERE nama = 'Bank BTN'),     'KPR Gapura Fix 5 Tahun',     9.35, 20),
  ((SELECT id FROM banks WHERE nama = 'Bank BRI'),     'BRIGuna Rumah Fix 3 Tahun',  8.38, 20),
  ((SELECT id FROM banks WHERE nama = 'Bank Mandiri'), 'KPR Moving Fix 5 Tahun',     8.80, 20),
  ((SELECT id FROM banks WHERE nama = 'Bank BCA'),     'KPR Fixed 3 Tahun',          8.85, 20);

-- Document checklists (order = the order in the Flutter app)
INSERT INTO checklist_templates (jenis, urutan, nama)
SELECT 'secondary', t.n, t.nama FROM unnest(ARRAY[
  'KTP','Kartu Keluarga','NPWP','Slip gaji 3 bulan','Rekening koran 3 bulan',
  'Buku nikah / surat single','Sertifikat asli penjual','PBB terakhir',
  'PBG / IMB penjual','Akta jual beli penjual'
]) WITH ORDINALITY AS t(nama, n);

INSERT INTO checklist_templates (jenis, urutan, nama)
SELECT 'baru', t.n, t.nama FROM unnest(ARRAY[
  'KTP','Kartu Keluarga','NPWP','Slip gaji 3 bulan','Surat Pesanan Rumah (SPR)',
  'Bukti DP ke developer','Buku nikah / surat single'
]) WITH ORDINALITY AS t(nama, n);

INSERT INTO checklist_templates (jenis, urutan, nama)
SELECT 'takeover', t.n, t.nama FROM unnest(ARRAY[
  'KTP','Kartu Keluarga','NPWP','Perjanjian kredit lama','Sertifikat SHM / SHGB',
  'Riwayat angsuran 12 bulan'
]) WITH ORDINALITY AS t(nama, n);

-- Service categories (the three KPR types; your group can add more later)
INSERT INTO service_categories (kode, nama) VALUES
  ('secondary', 'KPR Secondary'),
  ('baru',      'KPR Rumah Baru'),
  ('takeover',  'KPR Take-Over');

-- Articles (paragraphs separated by a blank line = \n\n)
INSERT INTO articles (judul, ringkas, isi, created_at) VALUES
('Bunga KPR fixed 3 tahun turun ke 7,88%',
 'Beberapa bank menyesuaikan bunga fixed-nya setelah suku bunga acuan stabil. Cek dampaknya ke angsuranmu di kalkulator.',
 E'Tiga bank besar menurunkan bunga KPR periode fixed 3 tahun menjadi rata-rata 7,88% pada November 2026. Penurunan ini mengikuti suku bunga acuan yang stabil sejak kuartal ketiga.\n\nBagi calon debitur yang sedang membandingkan bank, selisih 0,5% terasa signifikan. Pada pinjaman Rp 600 juta dengan tenor 15 tahun, selisih angsuran bisa mencapai sekitar Rp 200 ribu per bulan.\n\nBunga fixed hanya berlaku di periode awal. Setelah itu kredit beralih ke skema floating yang mengikuti suku acuan, jadi hitung juga skenario terburuk sebelum memilih.',
 '2026-11-15'),
('DP 0% kembali ditawarkan: baca dulu bunga tahun berikutnya',
 'Promo uang muka nol menarik, tapi perhitungkan total bunga setelah periode promo berakhir.',
 E'Sejumlah developer bekerja sama dengan bank menawarkan kembali skema DP 0% untuk perumahan tertentu. Skema ini menolong pembeli yang belum menabung uang muka.\n\nYang jarang dibaca: setelah tahun promo, bunga kerap melonjak dan angsuran naik signifikan. Pahami jadwal bunga dalam SP3K sebelum menandatangani.\n\nGunakan kalkulator E-KPR untuk membandingkan skenario DP 0% dengan DP 10 sampai 20% agar keputusanmu berbasis angka, bukan slogan.',
 '2026-11-12'),
('Cek fisik sertifikat: 5 hal yang wajib ada sebelum tanda tangan AJB',
 'Sebelum akad, pastikan sertifikat lolos cek fisik di BPN dan datanya konsisten.',
 E'Cek fisik sertifikat adalah tahap yang membedakan pembelian aman dari masalah bertahun-tahun. Pastikan lima hal ini sebelum menandatangani AJB.\n\nPertama, nomor sertifikat sesuai buku tanah di BPN. Kedua, nama penjual tercatat sebagai pemilik. Ketiga, status hak jelas, SHM atau SHGB. Keempat, tidak ada sitaan atau sengketa. Kelima, luas dan batas tanah sesuai hasil ukur ulang bila perlu.\n\nNotarismu akan membantu proses ini. Tahapan lengkapnya bisa kamu pantau di layar Status.',
 '2026-11-08');

-- Glossary
INSERT INTO glossary_terms (istilah, arti) VALUES
('SP3K', 'Surat Persetujuan Penyediaan Kredit. Surat resmi dari bank bahwa KPR-mu disetujui beserta plafon, bunga, dan tenornya. Berlaku untuk waktu terbatas, jadi periksa tanggal kadaluarsanya.'),
('AJB', 'Akta Jual Beli. Akta otentik perpindahan kepemilikan yang dibuat PPAT atau notaris. Wajib ditandatangani di hadapan notaris.'),
('APHT', 'Akta Pemberian Hak Tanggungan. Akta yang menjadikan rumahmu agunan bank sampai kredit lunas.'),
('SKMHT', 'Surat Kuasa Membebankan Hak Tanggungan. Kuasa untuk membuat APHT di kemudian hari, biasanya ditandatangani bersamaan dengan akad.'),
('Akad kredit', 'Kesepakatan resmi pencairan KPR antara kamu dan bank, ditandatangani bersama notaris. Setelah akad, angsuran dimulai.'),
('BPHTB', 'Bea Perolehan Hak atas Tanah dan Bangunan. Pajak yang dibayar pembeli, umumnya 5% dari NJOP setelah dikurangi pengurang yang berlaku di daerah setempat.'),
('PNBP', 'Penerimaan Negara Bukan Pajak. Biaya resmi ke BPN untuk melayani penerbitan dan balik nama sertifikat. Besarnya mengikuti tarif yang berlaku.'),
('NJOP', 'Nilai Jual Objek Pajak. Nilai tanah dan bangunan menurut fiskus, dipakai sebagai dasar hitung BPHTB dan PBB. Bisa berbeda dari harga transaksi.'),
('Balik nama', 'Proses mengganti nama pemilik pada sertifikat di Kantor BPN setelah AJB. Tahap terakhir pembelian rumah secondary.'),
('Plafon kredit', 'Jumlah maksimum pinjaman yang disetujui bank. Ditentukan dari penghasilan, rasio angsuran, dan nilai agunan.'),
('LTV', 'Loan to Value. Perbandingan pinjaman terhadap harga rumah. Batas LTV diatur OJK dan berbeda per kategori rumah, dan batas itu menentukan DP minimal-mu.'),
('DSR / rasio angsuran', 'Debt Service Ratio, yaitu porsi penghasilan yang dipakai untuk angsuran. Bank umumnya menginginkan maksimal 30 sampai 35% agar keuanganmu tetap sehat.'),
('SHM vs SHGB', 'Sertifikat Hak Milik (kepemilikan penuh) dibanding Hak Guna Bangunan (hak atas bangunan untuk jangka waktu tertentu). KPR di atas SHGB perlu diperhatikan sisa masa berlakunya.'),
('Fixed vs floating', 'Bunga tetap (fixed) konstan di periode awal. Setelah itu mengikuti suku acuan (floating). Hitung selalu skenario floating sebelum memilih bank.');