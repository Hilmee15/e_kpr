import 'dart:async';

import 'package:flutter/foundation.dart';

import 'format.dart';
import 'models.dart';

/// Alasan penolakan yang dipakai simulasi pemeriksaan admin.
const catatanDitolak =
    'Halaman 3 tidak terbaca. Foto ulang dengan cahaya cukup dan pastikan '
    'semua sudut terlihat.';

/// Dokumen yang ditolak satu kali oleh simulasi, agar alur "ditolak lalu
/// foto ulang" bisa dicoba.
const _ditolakSekali = {'Slip gaji 3 bulan'};

/// Data proses yang dimiliki satu nasabah.
class UserSpace {
  KprCase? kprCase;

  /// Checklist dokumen per jenis KPR, dibuat saat jenis itu pertama dibuka.
  final Map<String, List<DocItem>> dokumen = {};

  final List<NotifItem> notifications = [];
}

/// Seluruh state aplikasi. Satu-satunya akun bawaan adalah admin. Nasabah
/// mendaftar sendiri, dan setiap nasabah punya UserSpace kosong.
class AppStore extends ChangeNotifier {
  AppStore._() {
    _seed();
  }

  static final AppStore I = AppStore._();

  /// Kode OTP tunggal untuk semua login. Pengiriman sungguhan belum ada.
  static const otpDemo = '123456';

  final List<UserProfile> users = [];
  final List<Bank> banks = [];
  final List<NewsItem> news = [];
  final List<Notary> notaries = [];
  final List<GlossTerm> kamus = [];

  UserProfile? session;

  final Map<String, UserSpace> _spaces = {};
  int _idSeq = 0;
  int _kasusSeq = 0;

  UserProfile? get user => session;
  bool get isAdmin => session?.isAdmin ?? false;
  List<UserProfile> get nasabah => [
    for (final u in users)
      if (!u.isAdmin) u,
  ];

  KprCase? get myCase {
    final u = user;
    return u == null ? null : _spaces[u.id]?.kprCase;
  }

  /// Pengajuan yang masih berjalan. Pengajuan yang sudah selesai tidak dihitung.
  KprCase? get activeCase {
    final c = myCase;
    return c == null || c.selesai ? null : c;
  }

  Notary? get myNotary {
    final id = activeCase?.notaryId;
    return id == null ? null : notaryById(id);
  }

  int get pengajuanAktif =>
      _spaces.values.where((s) => s.kprCase?.selesai == false).length;

  List<NotifItem> get notifications {
    final u = user;
    return u == null ? const [] : (_spaces[u.id]?.notifications ?? const []);
  }

  int get unreadCount => notifications.where((n) => !n.dibaca).length;

  String _nextId(String prefix) => '$prefix${++_idSeq}';

  UserSpace _spaceOf(UserProfile u) => _spaces.putIfAbsent(u.id, UserSpace.new);

  void _notify(String ownerId, String judul, String isi) {
    final s = _spaces[ownerId];
    if (s == null) return;
    final now = DateTime.now();
    s.notifications.insert(
      0,
      NotifItem(
        id: _nextId('x'),
        judul: judul,
        isi: isi,
        waktu: '${tanggalSingkat(now)}, ${jamStamp(now)}',
        dibaca: false,
      ),
    );
  }

  // Akun dan masuk

  UserProfile? _cariHp(String hp) {
    final d = hanyaAngka(hp);
    if (d.length <= 5) return null;
    for (final u in users) {
      if (hanyaAngka(u.hp) == d) return u;
    }
    return null;
  }

  bool isHpRegistered(String hp) => _cariHp(hp) != null;

  /// Mengembalikan pesan kesalahan, atau null bila berhasil.
  String? loginHp(String hp, String code) {
    if (code != otpDemo) return 'Kode OTP salah. Untuk demo gunakan 123456.';
    final u = _cariHp(hp);
    if (u == null) return 'Nomor HP belum terdaftar. Daftar dulu ya.';
    _bukaSesi(u);
    return null;
  }

  String? loginEmail(String email, String password) {
    final dicari = email.trim().toLowerCase();
    for (final u in users) {
      if (u.email.toLowerCase() == dicari && u.password == password) {
        _bukaSesi(u);
        return null;
      }
    }
    return 'Email atau kata sandi salah.';
  }

  void _bukaSesi(UserProfile u) {
    session = u;
    _spaceOf(u);
    notifyListeners();
  }

  /// Mendaftarkan nasabah baru. Format isian divalidasi layar; di sini hanya
  /// dicek keunikan email dan nomor HP.
  String? register({
    required String nama,
    required String email,
    required String hp,
    required String password,
  }) {
    final emailBersih = email.trim();
    final d = hanyaAngka(hp);
    for (final u in users) {
      if (u.email.toLowerCase() == emailBersih.toLowerCase()) {
        return 'Email ini sudah terdaftar.';
      }
      if (hanyaAngka(u.hp) == d) return 'Nomor HP ini sudah terdaftar.';
    }
    final u = UserProfile(
      id: _nextId('u'),
      nama: nama.trim(),
      email: emailBersih,
      hp: hp.trim(),
      password: password,
    );
    users.add(u);
    _spaces[u.id] = UserSpace();
    _notify(
      u.id,
      'Selamat datang di E-KPR',
      'Verifikasi identitas dengan e-KTP dan selfie untuk mulai mengajukan KPR.',
    );
    _bukaSesi(u);
    return null;
  }

  String? resetPassword({
    required String hp,
    required String code,
    required String baru,
  }) {
    final u = _cariHp(hp);
    if (u == null) return 'Nomor HP tidak ditemukan.';
    if (code != otpDemo) return 'Kode OTP salah. Untuk demo gunakan 123456.';
    if (baru.length < 6) return 'Kata sandi minimal 6 karakter.';
    u.password = baru;
    return null;
  }

  void logout() {
    session = null;
    notifyListeners();
  }

  /// Simulasi: admin menyetujui verifikasi tiga detik setelah dikirim.
  void submitVerification() {
    final u = user;
    if (u == null || u.verified || u.verifying) return;
    u.verifying = true;
    _notify(
      u.id,
      'Verifikasi identitas dikirim',
      'Admin sedang memeriksa foto e-KTP dan selfie-mu.',
    );
    notifyListeners();
    Timer(const Duration(seconds: 3), () {
      u.verifying = false;
      u.verified = true;
      _notify(
        u.id,
        'Identitas terverifikasi',
        'Akunmu kini berstatus terverifikasi e-KTP.',
      );
      notifyListeners();
    });
  }

  // Pengajuan

  void startCase({required String jenis, required String rumah}) {
    final u = user;
    if (u == null || u.isAdmin) return;
    final now = DateTime.now();
    _kasusSeq += 1;
    final ref =
        'KPR-${now.year % 100}${now.month.toString().padLeft(2, '0')}-'
        '${_kasusSeq.toString().padLeft(4, '0')}';
    final c = KprCase(
      ownerId: u.id,
      ref: ref,
      jenis: jenis,
      rumah: rumah.trim(),
      notaryId: null,
      mulai: tanggalPanjang(now),
      stageIndex: 0,
      stages: [
        for (final (nama, keterangan) in tahapanPengajuan)
          Stage(nama: nama, keterangan: keterangan),
      ],
    );
    _spaceOf(u).kprCase = c;
    _notify(
      u.id,
      'Pengajuan dibuat',
      'Pengajuan $ref masuk tahap verifikasi dokumen.',
    );
    notifyListeners();
  }

  /// Melanjutkan ke tahap berikutnya. Mengembalikan false bila sudah selesai.
  bool advanceStage() {
    final u = user;
    final c = activeCase;
    if (u == null || c == null) return false;
    final selesai = c.stages[c.stageIndex];
    selesai.tanggal = tanggalSingkat(DateTime.now());
    c.stageIndex += 1;
    final berikut = c.tahapBerjalan;
    _notify(
      u.id,
      berikut == null ? 'Pengajuan selesai' : 'Tahap selesai: ${selesai.nama}',
      berikut == null
          ? 'Balik nama sertifikat selesai. Selamat menempati rumah baru!'
          : 'Lanjut ke: ${berikut.nama}.',
    );
    notifyListeners();
    return true;
  }

  void pickNotary(String id) {
    final u = user;
    final c = activeCase;
    if (u == null || c == null) return;
    c.notaryId = id;
    _notify(
      u.id,
      'Notaris dipilih',
      '${notaryById(id)?.nama ?? 'Notaris'} kini menangani pengajuan ${c.ref}.',
    );
    notifyListeners();
  }

  Notary? notaryById(String id) {
    for (final n in notaries) {
      if (n.id == id) return n;
    }
    return null;
  }

  // Dokumen

  List<DocItem> docsFor(String jenis) {
    final u = user;
    if (u == null) return const [];
    return _spaceOf(u).dokumen.putIfAbsent(
      jenis,
      () => [
        for (final nama in checklistDokumen[jenis] ?? const [])
          DocItem(nama: nama),
      ],
    );
  }

  /// Jumlah dokumen yang sudah terkirim dan jumlah seluruh dokumen.
  (int, int) docProgress(String jenis) {
    final list = docsFor(jenis);
    return (list.where((d) => d.status != DocStatus.belum).length, list.length);
  }

  /// Simulasi mengunggah dokumen "belum" yang pertama pada checklist.
  /// Mengembalikan null bila semua dokumen sudah terkirim.
  DocItem? uploadNextDoc(String jenis) {
    final u = user;
    if (u == null) return null;
    final list = docsFor(jenis);
    for (final d in list) {
      if (d.status == DocStatus.belum) {
        _periksa(u.id, d, ditolak: _ditolakSekali.contains(d.nama));
        notifyListeners();
        return d;
      }
    }
    return null;
  }

  /// Mengirim ulang dokumen yang ditolak. Kali ini lolos.
  void retryDoc(String jenis, int index) {
    final u = user;
    if (u == null) return;
    _periksa(u.id, docsFor(jenis)[index], ditolak: false);
    notifyListeners();
  }

  /// Simulasi pemeriksaan admin: hasil keluar empat detik setelah dikirim.
  void _periksa(String ownerId, DocItem d, {required bool ditolak}) {
    d.status = DocStatus.menunggu;
    final berkas =
        '${_slug(d.nama)}-${DateTime.now().millisecondsSinceEpoch % 10000}.jpg';
    d.berkas = berkas;
    d.catatan = null;
    _notify(ownerId, 'Dokumen diterima admin', '${d.nama} sedang diperiksa.');
    Timer(const Duration(seconds: 4), () {
      if (ditolak) {
        d.status = DocStatus.ditolak;
        d.catatan = catatanDitolak;
        _notify(ownerId, 'Dokumen ditolak: ${d.nama}', catatanDitolak);
      } else {
        d.status = DocStatus.lolos;
        _notify(
          ownerId,
          'Dokumen lolos verifikasi',
          '${d.nama} dinyatakan sah oleh admin.',
        );
      }
      notifyListeners();
    });
  }

  String _slug(String teks) => teks
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
      .replaceAll(RegExp(r'^-|-$'), '');

  // Notifikasi

  void markNotifRead(String id) {
    for (final n in notifications) {
      if (n.id == id) n.dibaca = true;
    }
    notifyListeners();
  }

  void markAllRead() {
    for (final n in notifications) {
      n.dibaca = true;
    }
    notifyListeners();
  }

  // Profil

  void updateProfile({
    String? nama,
    String? email,
    String? hp,
    String? alamat,
    String? pekerjaan,
    int? penghasilan,
    int? pengeluaran,
  }) {
    final u = user;
    if (u == null) return;
    if (nama != null && nama.trim().isNotEmpty) u.nama = nama.trim();
    if (email != null && email.trim().isNotEmpty) u.email = email.trim();
    if (hp != null && hp.trim().isNotEmpty) u.hp = hp.trim();
    if (alamat != null) u.alamat = alamat.trim();
    if (pekerjaan != null) u.pekerjaan = pekerjaan.trim();
    if (penghasilan != null) u.penghasilan = penghasilan;
    if (pengeluaran != null) u.pengeluaran = pengeluaran;
    notifyListeners();
  }

  // Kalkulator

  /// Produk KPR dari seluruh bank, diurutkan dari angsuran paling ringan.
  List<ProductRec> productRecommendations({
    required double pokok,
    required int tenor,
  }) {
    final recs = <ProductRec>[];
    for (final b in banks) {
      for (final p in b.produk) {
        final t = tenor < p.tenorMax ? tenor : p.tenorMax;
        recs.add((bank: b, product: p, angsuran: anuitas(pokok, p.bunga, t)));
      }
    }
    recs.sort((a, b) => a.angsuran.compareTo(b.angsuran));
    return recs;
  }

  // Admin

  void verifyUser(String id) {
    for (final u in users) {
      if (u.id == id) {
        u.verified = true;
        u.verifying = false;
        _notify(
          u.id,
          'Identitas terverifikasi',
          'Akunmu kini berstatus terverifikasi e-KTP.',
        );
      }
    }
    notifyListeners();
  }

  void updateUser(
    String id, {
    required String nama,
    required String email,
    required String hp,
  }) {
    for (final u in users) {
      if (u.id == id) {
        if (nama.trim().isNotEmpty) u.nama = nama.trim();
        if (email.trim().isNotEmpty) u.email = email.trim();
        if (hp.trim().isNotEmpty) u.hp = hp.trim();
      }
    }
    notifyListeners();
  }

  /// Akun admin tidak bisa dihapus.
  void deleteUser(String id) {
    users.removeWhere((u) => u.id == id && !u.isAdmin);
    _spaces.remove(id);
    notifyListeners();
  }

  String addBank({required String nama, required String alamat}) {
    final id = _nextId('b');
    banks.add(
      Bank(id: id, nama: nama.trim(), alamat: alamat.trim(), produk: []),
    );
    notifyListeners();
    return id;
  }

  void updateBank(String id, {required String nama, required String alamat}) {
    for (final b in banks) {
      if (b.id == id) {
        b.nama = nama.trim();
        b.alamat = alamat.trim();
      }
    }
    notifyListeners();
  }

  void deleteBank(String id) {
    banks.removeWhere((b) => b.id == id);
    notifyListeners();
  }

  /// Menyimpan produk. [productId] null berarti produk baru.
  void saveProduct(
    String bankId, {
    String? productId,
    required String nama,
    required double bunga,
    required int tenorMax,
  }) {
    for (final b in banks) {
      if (b.id != bankId) continue;
      if (productId == null) {
        b.produk.add(
          BankProduct(
            id: _nextId('p'),
            nama: nama.trim(),
            bunga: bunga,
            tenorMax: tenorMax,
          ),
        );
      } else {
        for (final p in b.produk) {
          if (p.id == productId) {
            p.nama = nama.trim();
            p.bunga = bunga;
            p.tenorMax = tenorMax;
          }
        }
      }
    }
    notifyListeners();
  }

  void deleteProduct(String bankId, String productId) {
    for (final b in banks) {
      if (b.id == bankId) b.produk.removeWhere((p) => p.id == productId);
    }
    notifyListeners();
  }

  /// Menyimpan berita. [id] null berarti berita baru, diletakkan paling atas.
  void saveNews({
    String? id,
    required String judul,
    required String ringkas,
    required List<String> isi,
  }) {
    if (id == null) {
      news.insert(
        0,
        NewsItem(
          id: _nextId('n'),
          tanggal: tanggalPanjang(DateTime.now()),
          judul: judul.trim(),
          ringkas: ringkas.trim(),
          isi: isi,
        ),
      );
    } else {
      for (final n in news) {
        if (n.id == id) {
          n.judul = judul.trim();
          n.ringkas = ringkas.trim();
          n.isi = isi;
        }
      }
    }
    notifyListeners();
  }

  void deleteNews(String id) {
    news.removeWhere((n) => n.id == id);
    notifyListeners();
  }

  // Data bawaan

  /// Isi awal: satu akun admin, lalu data master contoh (bank, berita,
  /// notaris beserta ulasannya, dan kamus).
  void _seed() {
    users.add(
      UserProfile(
        id: 'adm',
        nama: 'Admin E-KPR',
        email: 'admin@ekpr.id',
        hp: '0811-0000-0000',
        password: 'admin123',
        isAdmin: true,
        verified: true,
      ),
    );

    banks.addAll([
      Bank(
        id: 'b1',
        nama: 'Bank BTN',
        alamat: 'Jakarta Pusat',
        produk: [
          BankProduct(
            id: 'p1',
            nama: 'KPR Gapura Fix 3 Tahun',
            bunga: 8.99,
            tenorMax: 20,
          ),
          BankProduct(
            id: 'p2',
            nama: 'KPR Gapura Fix 5 Tahun',
            bunga: 9.35,
            tenorMax: 20,
          ),
        ],
      ),
      Bank(
        id: 'b2',
        nama: 'Bank BRI',
        alamat: 'Jakarta Pusat',
        produk: [
          BankProduct(
            id: 'p3',
            nama: 'BRIGuna Rumah Fix 3 Tahun',
            bunga: 8.38,
            tenorMax: 20,
          ),
        ],
      ),
      Bank(
        id: 'b3',
        nama: 'Bank Mandiri',
        alamat: 'Jakarta Pusat',
        produk: [
          BankProduct(
            id: 'p4',
            nama: 'KPR Moving Fix 5 Tahun',
            bunga: 8.80,
            tenorMax: 20,
          ),
        ],
      ),
      Bank(
        id: 'b4',
        nama: 'Bank BCA',
        alamat: 'Jakarta Pusat',
        produk: [
          BankProduct(
            id: 'p5',
            nama: 'KPR Fixed 3 Tahun',
            bunga: 8.85,
            tenorMax: 20,
          ),
        ],
      ),
    ]);

    news.addAll([
      NewsItem(
        id: 'n1',
        tanggal: '15 Nov 2026',
        judul: 'Bunga KPR fixed 3 tahun turun ke 7,88%',
        ringkas:
            'Beberapa bank menyesuaikan bunga fixed-nya setelah suku bunga acuan stabil. Cek dampaknya ke angsuranmu di kalkulator.',
        isi: [
          'Tiga bank besar menurunkan bunga KPR periode fixed 3 tahun menjadi rata-rata 7,88% pada November 2026. Penurunan ini mengikuti suku bunga acuan yang stabil sejak kuartal ketiga.',
          'Bagi calon debitur yang sedang membandingkan bank, selisih 0,5% terasa signifikan. Pada pinjaman Rp 600 juta dengan tenor 15 tahun, selisih angsuran bisa mencapai sekitar Rp 200 ribu per bulan.',
          'Bunga fixed hanya berlaku di periode awal. Setelah itu kredit beralih ke skema floating yang mengikuti suku acuan, jadi hitung juga skenario terburuk sebelum memilih.',
        ],
      ),
      NewsItem(
        id: 'n2',
        tanggal: '12 Nov 2026',
        judul: 'DP 0% kembali ditawarkan: baca dulu bunga tahun berikutnya',
        ringkas:
            'Promo uang muka nol menarik, tapi perhitungkan total bunga setelah periode promo berakhir.',
        isi: [
          'Sejumlah developer bekerja sama dengan bank menawarkan kembali skema DP 0% untuk perumahan tertentu. Skema ini menolong pembeli yang belum menabung uang muka.',
          'Yang jarang dibaca: setelah tahun promo, bunga kerap melonjak dan angsuran naik signifikan. Pahami jadwal bunga dalam SP3K sebelum menandatangani.',
          'Gunakan kalkulator E-KPR untuk membandingkan skenario DP 0% dengan DP 10 sampai 20% agar keputusanmu berbasis angka, bukan slogan.',
        ],
      ),
      NewsItem(
        id: 'n3',
        tanggal: '8 Nov 2026',
        judul:
            'Cek fisik sertifikat: 5 hal yang wajib ada sebelum tanda tangan AJB',
        ringkas:
            'Sebelum akad, pastikan sertifikat lolos cek fisik di BPN dan datanya konsisten.',
        isi: [
          'Cek fisik sertifikat adalah tahap yang membedakan pembelian aman dari masalah bertahun-tahun. Pastikan lima hal ini sebelum menandatangani AJB.',
          'Pertama, nomor sertifikat sesuai buku tanah di BPN. Kedua, nama penjual tercatat sebagai pemilik. Ketiga, status hak jelas, SHM atau SHGB. Keempat, tidak ada sitaan atau sengketa. Kelima, luas dan batas tanah sesuai hasil ukur ulang bila perlu.',
          'Notarismu akan membantu proses ini. Tahapan lengkapnya bisa kamu pantau di layar Status.',
        ],
      ),
    ]);

    notaries.addAll([
      Notary(
        id: 'nt1',
        nama: 'Notaris Andi Wirawan, S.H., M.Kn',
        inisial: 'AW',
        kota: 'Depok',
        km: 2.1,
        tarif: 250000,
        rating: 4.9,
        ulasanCount: 127,
        spesialis: ['KPR secondary', 'take-over'],
        whatsapp: '6281290000001',
        ulasan: [
          Review(
            nama: 'Dewi L.',
            rating: 5,
            tanggal: 'Okt 2026',
            isi:
                'Cek sertifikat saya selesai 6 hari, komunikatif, semua biaya dijelaskan di awal.',
          ),
          Review(
            nama: 'Rangga P.',
            rating: 5,
            tanggal: 'Sep 2026',
            isi:
                'Dibantu sampai akad walaupun kredit saya agak ribet karena take-over.',
          ),
          Review(
            nama: 'Ibu Halimah',
            rating: 4,
            tanggal: 'Agu 2026',
            isi: 'Jawab chat cepat. Tarif konsultasi masuk akal.',
          ),
        ],
      ),
      Notary(
        id: 'nt2',
        nama: 'Notaris Sari Utami, S.H.',
        inisial: 'SU',
        kota: 'Bekasi',
        km: 5.4,
        tarif: 200000,
        rating: 4.8,
        ulasanCount: 86,
        spesialis: ['KPR rumah baru'],
        whatsapp: '6281290000001',
        ulasan: [
          Review(
            nama: 'Fajar N.',
            rating: 5,
            tanggal: 'Okt 2026',
            isi: 'Rapi soal dokumen SPR developer, tidak ada bolak-balik.',
          ),
          Review(
            nama: 'Ardi W.',
            rating: 4,
            tanggal: 'Jul 2026',
            isi: 'Penjelasan awal jelas, tinggal antre jadwal.',
          ),
        ],
      ),
      Notary(
        id: 'nt3',
        nama: 'Notaris Hendra Gunawan, S.H.',
        inisial: 'HG',
        kota: 'Depok',
        km: 3.8,
        tarif: 220000,
        rating: 4.7,
        ulasanCount: 54,
        spesialis: ['KPR secondary', 'akta & balik nama'],
        whatsapp: '6281290000001',
        ulasan: [
          Review(
            nama: 'Maya S.',
            rating: 5,
            tanggal: 'Sep 2026',
            isi: 'Balik nama selesai tanpa saya bolak-balik BPN.',
          ),
          Review(
            nama: 'Tono',
            rating: 4,
            tanggal: 'Mei 2026',
            isi: 'Sesuai janji waktu.',
          ),
        ],
      ),
      Notary(
        id: 'nt4',
        nama: 'Notaris Ratna Pertiwi, S.H.',
        inisial: 'RP',
        kota: 'Jakarta Timur',
        km: 8.9,
        tarif: 300000,
        rating: 4.9,
        ulasanCount: 143,
        spesialis: ['KPR secondary', 'KPR rumah baru'],
        whatsapp: '6281290000001',
        ulasan: [
          Review(
            nama: 'Gilang R.',
            rating: 5,
            tanggal: 'Okt 2026',
            isi: 'Sudah 2 keluarga kami urus lewat beliau. Amanah.',
          ),
          Review(
            nama: 'Sari M.',
            rating: 5,
            tanggal: 'Agu 2026',
            isi: 'Detail soal BPHTB dan NJOP dijelaskan sampai paham.',
          ),
        ],
      ),
      Notary(
        id: 'nt5',
        nama: 'Notaris Bambang Sutrisno, S.H.',
        inisial: 'BS',
        kota: 'Bogor',
        km: 14.2,
        tarif: 180000,
        rating: 4.6,
        ulasanCount: 38,
        spesialis: ['take-over', 'waris & hibah'],
        whatsapp: '6281290000001',
        ulasan: [
          Review(
            nama: 'Hendra K.',
            rating: 5,
            tanggal: 'Sep 2026',
            isi: 'Tarif paling ramah kantong, hasil tetap rapi.',
          ),
        ],
      ),
    ]);

    kamus.addAll([
      GlossTerm(
        istilah: 'SP3K',
        arti:
            'Surat Persetujuan Penyediaan Kredit. Surat resmi dari bank bahwa KPR-mu disetujui beserta plafon, bunga, dan tenornya. Berlaku untuk waktu terbatas, jadi periksa tanggal kadaluarsanya.',
      ),
      GlossTerm(
        istilah: 'AJB',
        arti:
            'Akta Jual Beli. Akta otentik perpindahan kepemilikan yang dibuat PPAT atau notaris. Wajib ditandatangani di hadapan notaris.',
      ),
      GlossTerm(
        istilah: 'APHT',
        arti:
            'Akta Pemberian Hak Tanggungan. Akta yang menjadikan rumahmu agunan bank sampai kredit lunas.',
      ),
      GlossTerm(
        istilah: 'SKMHT',
        arti:
            'Surat Kuasa Membebankan Hak Tanggungan. Kuasa untuk membuat APHT di kemudian hari, biasanya ditandatangani bersamaan dengan akad.',
      ),
      GlossTerm(
        istilah: 'Akad kredit',
        arti:
            'Kesepakatan resmi pencairan KPR antara kamu dan bank, ditandatangani bersama notaris. Setelah akad, angsuran dimulai.',
      ),
      GlossTerm(
        istilah: 'BPHTB',
        arti:
            'Bea Perolehan Hak atas Tanah dan Bangunan. Pajak yang dibayar pembeli, umumnya 5% dari NJOP setelah dikurangi pengurang yang berlaku di daerah setempat.',
      ),
      GlossTerm(
        istilah: 'PNBP',
        arti:
            'Penerimaan Negara Bukan Pajak. Biaya resmi ke BPN untuk melayani penerbitan dan balik nama sertifikat. Besarnya mengikuti tarif yang berlaku.',
      ),
      GlossTerm(
        istilah: 'NJOP',
        arti:
            'Nilai Jual Objek Pajak. Nilai tanah dan bangunan menurut fiskur, dipakai sebagai dasar hitung BPHTB dan PBB. Bisa berbeda dari harga transaksi.',
      ),
      GlossTerm(
        istilah: 'Balik nama',
        arti:
            'Proses mengganti nama pemilik pada sertifikat di Kantor BPN setelah AJB. Tahap terakhir pembelian rumah secondary.',
      ),
      GlossTerm(
        istilah: 'Plafon kredit',
        arti:
            'Jumlah maksimum pinjaman yang disetujui bank. Ditentukan dari penghasilan, rasio angsuran, dan nilai agunan.',
      ),
      GlossTerm(
        istilah: 'LTV',
        arti:
            'Loan to Value. Perbandingan pinjaman terhadap harga rumah. Batas LTV diatur OJK dan berbeda per kategori rumah, dan batas itu menentukan DP minimal-mu.',
      ),
      GlossTerm(
        istilah: 'DSR / rasio angsuran',
        arti:
            'Debt Service Ratio, yaitu porsi penghasilan yang dipakai untuk angsuran. Bank umumnya menginginkan maksimal 30 sampai 35% agar keuanganmu tetap sehat.',
      ),
      GlossTerm(
        istilah: 'SHM vs SHGB',
        arti:
            'Sertifikat Hak Milik (kepemilikan penuh) dibanding Hak Guna Bangunan (hak atas bangunan untuk jangka waktu tertentu). KPR di atas SHGB perlu diperhatikan sisa masa berlakunya.',
      ),
      GlossTerm(
        istilah: 'Fixed vs floating',
        arti:
            'Bunga tetap (fixed) konstan di periode awal. Setelah itu mengikuti suku acuan (floating). Hitung selalu skenario floating sebelum memilih bank.',
      ),
    ]);
  }
}

final store = AppStore.I;
