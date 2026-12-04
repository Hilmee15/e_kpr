/// Akun yang bisa masuk ke aplikasi, baik nasabah maupun admin. Sandi tidak
/// pernah disimpan di sisi aplikasi; autentikasi ditangani server lewat JWT.
class UserProfile {
  UserProfile({
    required this.id,
    required this.nama,
    required this.email,
    required this.hp,
    this.isAdmin = false,
    this.verified = false,
    this.pekerjaan = '',
    this.penghasilan = 0,
    this.pengeluaran = 0,
    this.alamat = '',
  });

  final String id;
  String nama;
  String email;
  String hp;
  final bool isAdmin;
  bool verified;
  bool verifying = false;
  String pekerjaan;
  int penghasilan;
  int pengeluaran;
  String alamat;

  String get inisial {
    final kata = nama.trim().split(RegExp(r'\s+')).where((k) => k.isNotEmpty);
    return kata.isEmpty
        ? '?'
        : kata.take(2).map((k) => k[0]).join().toUpperCase();
  }
}

class NewsItem {
  NewsItem({
    required this.id,
    required this.tanggal,
    required this.judul,
    required this.ringkas,
    required this.isi,
  });

  final String id;
  final String tanggal;
  String judul;
  String ringkas;
  List<String> isi;
}

class BankProduct {
  BankProduct({
    required this.id,
    required this.nama,
    required this.bunga,
    required this.tenorMax,
  });

  final String id;
  String nama;
  double bunga;
  int tenorMax;
}

class Bank {
  Bank({
    required this.id,
    required this.nama,
    required this.alamat,
    required this.produk,
  });

  final String id;
  String nama;
  String alamat;
  List<BankProduct> produk;
}

class Review {
  Review({
    required this.nama,
    required this.rating,
    required this.tanggal,
    required this.isi,
  });

  final String nama;
  final int rating;
  final String tanggal;
  final String isi;
}

class Notary {
  Notary({
    required this.id,
    required this.nama,
    required this.inisial,
    required this.kota,
    required this.km,
    required this.tarif,
    required this.rating,
    required this.ulasanCount,
    required this.spesialis,
    required this.whatsapp,
    required this.ulasan,
  });

  final String id;
  final String nama;
  final String inisial;
  final String kota;
  final double km;
  final int tarif;
  final double rating;
  final int ulasanCount;
  final List<String> spesialis;

  /// Nomor WhatsApp untuk konsultasi, format internasional tanpa tanda plus.
  final String whatsapp;
  final List<Review> ulasan;
}

enum DocStatus { belum, menunggu, lolos, ditolak }

class DocItem {
  DocItem({
    required this.nama,
    this.id = '',
    this.status = DocStatus.belum,
    this.berkas,
    this.catatan,
  });

  final String nama;

  /// Id slot dokumen di server; kosong untuk checklist yang belum terhubung
  /// pengajuan.
  final String id;
  DocStatus status;

  /// Nama berkas yang terakhir diunggah.
  String? berkas;

  /// Catatan admin: alasan penolakan atau keterangan pemeriksaan.
  String? catatan;
}

/// Satu tahap pengajuan. [keterangan] menjelaskan tahapnya, [tanggal] terisi
/// saat tahap selesai.
class Stage {
  Stage({required this.nama, required this.keterangan, this.tanggal});

  final String nama;
  final String keterangan;
  String? tanggal;
}

class KprCase {
  KprCase({
    required this.ownerId,
    required this.ref,
    required this.jenis,
    required this.rumah,
    required this.notaryId,
    required this.mulai,
    required this.stageIndex,
    required this.stages,
    this.id = '',
  });

  final String ownerId;

  /// Id pengajuan di server; kosong bila pengajuan belum tersimpan.
  final String id;
  final String ref;
  final String jenis;
  final String rumah;
  String? notaryId;
  final String mulai;
  int stageIndex;
  final List<Stage> stages;

  bool get selesai => stageIndex >= stages.length;

  Stage? get tahapBerjalan => selesai ? null : stages[stageIndex];
}

class NotifItem {
  NotifItem({
    required this.id,
    required this.judul,
    required this.isi,
    required this.waktu,
    required this.dibaca,
  });

  final String id;
  final String judul;
  final String isi;
  final String waktu;
  bool dibaca;
}

class GlossTerm {
  GlossTerm({required this.istilah, required this.arti});

  final String istilah;
  final String arti;
}

/// Komplain dari sudut pandang admin: siapa, soal apa, dan status penanganan.
class DisputeItem {
  DisputeItem({
    required this.id,
    required this.userNama,
    required this.caseRef,
    required this.subjek,
    required this.isi,
    required this.status,
    required this.adminNote,
  });

  final String id;
  final String userNama;
  final String caseRef;
  final String subjek;
  final String isi;
  final String status;
  final String adminNote;
}

/// Rekomendasi produk KPR untuk satu kombinasi pinjaman.
typedef ProductRec = ({Bank bank, BankProduct product, double angsuran});

/// Label jenis KPR, dipakai di judul pengajuan dan checklist dokumen.
const jenisKprLabel = {
  'secondary': 'KPR Secondary',
  'baru': 'KPR Rumah Baru',
  'takeover': 'KPR Take-Over',
};

/// Checklist dokumen per jenis KPR, sesuai daftar di catatan fitur.
const checklistDokumen = {
  'secondary': [
    'KTP',
    'Kartu Keluarga',
    'NPWP',
    'Slip gaji 3 bulan',
    'Rekening koran 3 bulan',
    'Buku nikah / surat single',
    'Sertifikat asli penjual',
    'PBB terakhir',
    'PBG / IMB penjual',
    'Akta jual beli penjual',
  ],
  'baru': [
    'KTP',
    'Kartu Keluarga',
    'NPWP',
    'Slip gaji 3 bulan',
    'Surat Pesanan Rumah (SPR)',
    'Bukti DP ke developer',
    'Buku nikah / surat single',
  ],
  'takeover': [
    'KTP',
    'Kartu Keluarga',
    'NPWP',
    'Perjanjian kredit lama',
    'Sertifikat SHM / SHGB',
    'Riwayat angsuran 12 bulan',
  ],
};

/// Tahap pengajuan dari awal sampai selesai, berpasangan dengan penjelasnya.
/// Urutannya mengikuti alur "lacak paket" di catatan fitur.
const tahapanPengajuan = [
  (
    'Verifikasi dokumen',
    'Admin memeriksa kelengkapan dan keaslian dokumenmu. Estimasi 1x24 jam '
        'setelah semua dokumen terunggah.',
  ),
  (
    'Analisis kredit bank',
    'Bank menilai kelayakan kredit dari penghasilan, rasio angsuran, dan '
        'riwayat kredit. Estimasi 3 sampai 7 hari kerja.',
  ),
  (
    'SP3K terbit',
    'Bank menerbitkan Surat Persetujuan Penyediaan Kredit berisi plafon, '
        'bunga, dan tenor yang disetujui.',
  ),
  (
    'Cek sertifikat di BPN',
    'Notaris memeriksa keaslian dan status sertifikat secara fisik di kantor '
        'pertanahan. Estimasi 5 sampai 10 hari kerja.',
  ),
  (
    'Pembuatan akta (AJB & APHT)',
    'Notaris menyiapkan Akta Jual Beli dan Akta Pemberian Hak Tanggungan.',
  ),
  (
    'Jadwal tanda tangan akad',
    'Akad kredit dan akta ditandatangani di hadapan notaris sesuai jadwal '
        'yang disepakati.',
  ),
  (
    'Balik nama sertifikat',
    'Sertifikat diterbitkan atas namamu dan diserahkan. Pengajuan selesai.',
  ),
];

/// Tahap pertama yang dikerjakan notaris: cek sertifikat di BPN.
const indexTahapNotaris = 3;
