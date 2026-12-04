import 'package:flutter/foundation.dart';

import 'api.dart';
import 'api_client.dart';
import 'format.dart';
import 'models.dart';

/// Data proses yang dimiliki satu nasabah.
class UserSpace {
  KprCase? kprCase;

  /// Checklist dokumen per jenis KPR. Jenis pengajuan aktif diisi dari server;
  /// jenis lain berisi template kosong untuk dilihat saja.
  final Map<String, List<DocItem>> dokumen = {};

  List<NotifItem> notifications = [];
}

/// Seluruh state aplikasi. Konten publik diisi dari server saat boot; seed
/// lokal dipakai sebagai tampilan awal dan fallback saat server tak terjangkau.
class AppStore extends ChangeNotifier {
  AppStore._() {
    _seedKonten();
  }

  static final AppStore I = AppStore._();

  final api = Api(ApiClient());

  final List<Bank> banks = [];
  final List<NewsItem> news = [];
  final List<Notary> notaries = [];
  final List<GlossTerm> kamus = [];

  UserProfile? session;

  /// Status verifikasi identitas user aktif: belum/menunggu/lolos/ditolak.
  String? verifStatus;

  final Map<String, UserSpace> _spaces = {};

  /// Daftar nasabah untuk admin, hasil [adminRefresh].
  List<UserProfile> _nasabah = [];

  /// Jumlah pengajuan aktif versi server, untuk kartu dashboard admin.
  int _pengajuanAktifServer = 0;

  UserProfile? get user => session;
  bool get isAdmin => session?.isAdmin ?? false;
  List<UserProfile> get nasabah => _nasabah;
  int get pengajuanAktif => _pengajuanAktifServer;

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

  List<NotifItem> get notifications {
    final u = user;
    return u == null ? const [] : (_spaces[u.id]?.notifications ?? const []);
  }

  int get unreadCount => notifications.where((n) => !n.dibaca).length;

  UserSpace _spaceOf(UserProfile u) => _spaces.putIfAbsent(u.id, UserSpace.new);

  void _sinkronVerifikasi() {
    final u = user;
    if (u == null) return;
    u.verified = verifStatus == 'lolos';
    u.verifying = verifStatus == 'menunggu';
  }

  // Boot dan muat ulang

  /// Dipanggil splash: pulihkan sesi dari token tersimpan, lalu tarik data
  /// server. Kegagalan jaringan tidak menghapus token dan tidak boleh membuat
  /// aplikasi macet; konten publik jatuh ke seed lokal.
  Future<void> boot() async {
    await api.c.loadToken();
    if (api.c.hasToken) {
      try {
        session = await api.profile();
        _spaceOf(session!);
        await _muatDataUser();
      } on ApiError {
        // token ditolak server: buang supaya pemakai login ulang
        session = null;
        await api.c.clearToken();
      } catch (_) {
        // server tidak terjangkau: token dan seed lokal tetap dipakai
      }
    }
    try {
      final home = await api.loadHome();
      banks
        ..clear()
        ..addAll(home.banks);
      news
        ..clear()
        ..addAll(home.news);
      kamus
        ..clear()
        ..addAll(home.kamus);
    } catch (_) {
      // offline: seed tetap dipakai
    }
    notifyListeners();
  }

  /// Tarik data milik user yang sedang login: pengajuan, notifikasi,
  /// verifikasi; ditambah daftar nasabah bila admin.
  Future<void> _muatDataUser() async {
    final u = user;
    if (u == null) return;
    if (u.isAdmin) {
      await adminRefresh();
      return;
    }
    try {
      verifStatus = await api.verificationStatus();
      _sinkronVerifikasi();
    } on ApiError {
      verifStatus = null;
    }
    await refreshCase();
    await loadNotifications();
  }

  Future<void> refreshCase() async {
    final u = user;
    if (u == null || u.isAdmin) return;
    final hasil = await api.myCase();
    final space = _spaceOf(u);
    space.kprCase = hasil?.kasus;
    if (hasil != null) {
      space.dokumen[hasil.kasus.jenis] = hasil.dokumen;
    }
    notifyListeners();
  }

  Future<void> loadNotifications() async {
    final u = user;
    if (u == null || u.isAdmin) return;
    try {
      final space = _spaceOf(u);
      space.notifications = await api.notifications();
      notifyListeners();
    } on ApiError {
      // biarkan daftar sebelumnya
    }
  }

  // Akun dan masuk

  /// Mengembalikan pesan kesalahan, atau null bila berhasil.
  Future<String?> loginEmail(String email, String password) async {
    try {
      final r = await api.login(email, password);
      await api.c.saveToken(r.token);
      session = r.user;
      _spaceOf(r.user);
      await _muatDataUser();
      notifyListeners();
      return null;
    } on ApiError catch (e) {
      return e.message;
    }
  }

  /// Mendaftarkan nasabah baru. Mengembalikan pesan kesalahan, atau null.
  Future<String?> register({
    required String nama,
    required String email,
    required String hp,
    required String password,
  }) async {
    try {
      final r = await api.register(
        nama: nama,
        email: email,
        hp: hp,
        password: password,
      );
      await api.c.saveToken(r.token);
      session = r.user;
      _spaceOf(r.user);
      await _muatDataUser();
      notifyListeners();
      return null;
    } on ApiError catch (e) {
      return e.message;
    }
  }

  /// Minta token reset sandi. Mode dev server mengembalikan token langsung.
  Future<String?> requestReset(String email) async {
    try {
      return await api.requestReset(email);
    } on ApiError catch (e) {
      return e.message;
    }
  }

  /// Simpan sandi baru memakai token reset.
  Future<String?> resetPassword({required String token, required String baru}) async {
    try {
      await api.resetPassword(token, baru);
      return null;
    } on ApiError catch (e) {
      return e.message;
    }
  }

  void logout() {
    session = null;
    verifStatus = null;
    _nasabah = [];
    _pengajuanAktifServer = 0;
    api.c.clearToken();
    notifyListeners();
  }

  // Verifikasi identitas

  /// Unggah foto KTP dan selfie untuk diverifikasi admin.
  Future<String?> submitVerification({
    required String ktpPath,
    required String selfiePath,
  }) async {
    final u = user;
    if (u == null) return 'harus login dulu';
    try {
      await api.submitVerification(ktpPath: ktpPath, selfiePath: selfiePath);
      verifStatus = 'menunggu';
      _sinkronVerifikasi();
      notifyListeners();
      return null;
    } on ApiError catch (e) {
      return e.message;
    }
  }

  // Pengajuan

  Future<String?> startCase({required String jenis, required String rumah}) async {
    final u = user;
    if (u == null || u.isAdmin) return null;
    try {
      await api.startCase(jenis: jenis, rumah: rumah);
      await refreshCase();
      await loadNotifications();
      return null;
    } on ApiError catch (e) {
      return e.message;
    }
  }

  /// Tarik status pengajuan terbaru dari server. Dipakai tombol perbarui di
  /// tab Status; tahapan hanya bergerak lewat keputusan admin.
  Future<void> advanceStage() => refreshCase();

  void pickNotary(String id) {
    // Fitur notaris belum terhubung server; pilihan hanya tersimpan lokal.
    final c = activeCase;
    if (c == null) return;
    c.notaryId = id;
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

  /// Unggah berkas [filePath] untuk slot dokumen [index] pada pengajuan aktif.
  /// Mengembalikan pesan kesalahan, atau null bila terkirim.
  Future<String?> uploadDoc(int index, String filePath) async {
    final u = user;
    final c = activeCase;
    if (u == null || c == null) return null;
    final docs = docsFor(c.jenis);
    if (index < 0 || index >= docs.length) return null;
    final doc = docs[index];
    if (doc.status == DocStatus.lolos) return 'dokumen ini sudah lolos verifikasi';
    try {
      await api.uploadDoc(caseId: c.id, docId: doc.id, filePath: filePath);
      await refreshCase();
      return null;
    } on ApiError catch (e) {
      return e.message;
    }
  }

  // Notifikasi

  void markNotifRead(String id) {
    for (final n in notifications) {
      if (n.id == id) {
        n.dibaca = true;
        api.markNotifRead(id);
      }
    }
    notifyListeners();
  }

  void markAllRead() {
    for (final n in notifications) {
      if (!n.dibaca) {
        n.dibaca = true;
        api.markNotifRead(n.id);
      }
    }
    notifyListeners();
  }

  // Profil

  Future<String?> updateProfile({
    String? nama,
    String? email,
    String? hp,
    String? alamat,
    String? pekerjaan,
    int? penghasilan,
    int? pengeluaran,
  }) async {
    final u = user;
    if (u == null) return null;
    try {
      await api.updateProfile(
        nama: nama ?? u.nama,
        email: email ?? u.email,
        hp: hp ?? u.hp,
        alamat: alamat ?? u.alamat,
        pekerjaan: pekerjaan ?? u.pekerjaan,
        penghasilan: penghasilan ?? u.penghasilan,
        pengeluaran: pengeluaran ?? u.pengeluaran,
      );
    } on ApiError catch (e) {
      return e.message;
    }
    await _muatUlangProfil();
    return null;
  }

  Future<void> _muatUlangProfil() async {
    final u = user;
    if (u == null) return;
    try {
      final p = await api.profile();
      // salin ke objek sesi yang sama supaya layar yang memegang referensi
      // lama tetap membaca nilai terbaru
      u.nama = p.nama;
      u.email = p.email;
      u.hp = p.hp;
      u.alamat = p.alamat;
      u.pekerjaan = p.pekerjaan;
      u.penghasilan = p.penghasilan;
      u.pengeluaran = p.pengeluaran;
      u.verified = verifStatus == 'lolos';
      notifyListeners();
    } on ApiError {
      // biarkan nilai lama
    }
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

  /// Tarik daftar nasabah dan jumlah pengajuan aktif untuk dashboard admin.
  Future<void> adminRefresh() async {
    try {
      final hasil = await Future.wait([
        api.adminUsers(),
        api.adminActiveCases(),
        api.adminVerifications(),
      ]);
      final users = hasil[0] as List<UserProfile>;
      final verifs = hasil[2] as List<({String id, String email, String status})>;
      for (final u in users) {
        final v = verifs.where((v) => v.email == u.email).toList();
        if (v.isEmpty) {
          u.verified = false;
          u.verifying = false;
        } else {
          final terbaru = v.first.status;
          u.verified = terbaru == 'lolos';
          u.verifying = terbaru == 'menunggu';
        }
      }
      _nasabah = users;
      _pengajuanAktifServer = hasil[1] as int;
      notifyListeners();
    } on ApiError {
      // biarkan data sebelumnya
    }
  }

  /// Setujui verifikasi identitas milik [userId].
  Future<void> verifyUser(String userId) async {
    final u = _nasabah.where((n) => n.id == userId).toList();
    if (u.isEmpty) return;
    try {
      final verifs = await api.adminVerifications();
      final milik = verifs.where((v) => v.email == u.first.email).toList();
      if (milik.isEmpty) return;
      await api.adminDecideVerification(milik.first.id, status: 'lolos');
      await adminRefresh();
    } on ApiError {
      // biarkan
    }
  }

  Future<void> updateUser(
    String id, {
    required String nama,
    required String email,
    required String hp,
  }) async {
    try {
      await api.adminEditUser(id, nama: nama, email: email, hp: hp);
      await adminRefresh();
    } on ApiError {
      // biarkan
    }
  }

  /// Akun admin tidak bisa dihapus (server menolak).
  Future<void> deleteUser(String id) async {
    try {
      await api.adminDeleteUser(id);
      await adminRefresh();
    } on ApiError {
      // biarkan
    }
  }

  Future<void> addBank({required String nama, required String alamat}) async {
    try {
      await api.adminAddBank(nama: nama, alamat: alamat);
      await _muatBank();
    } on ApiError {
      // biarkan
    }
  }

  Future<void> updateBank(String id, {required String nama, required String alamat}) async {
    try {
      await api.adminUpdateBank(id, nama: nama, alamat: alamat);
      await _muatBank();
    } on ApiError {
      // biarkan
    }
  }

  Future<void> deleteBank(String id) async {
    try {
      await api.adminDeleteBank(id);
      await _muatBank();
    } on ApiError {
      // biarkan
    }
  }

  /// Menyimpan produk. [productId] null berarti produk baru.
  Future<void> saveProduct(
    String bankId, {
    String? productId,
    required String nama,
    required double bunga,
    required int tenorMax,
  }) async {
    try {
      await api.adminSaveProduct(
        bankId,
        productId: productId,
        nama: nama,
        bunga: bunga,
        tenorMax: tenorMax,
      );
      await _muatBank();
    } on ApiError {
      // biarkan
    }
  }

  Future<void> deleteProduct(String bankId, String productId) async {
    try {
      await api.adminDeleteProduct(bankId, productId);
      await _muatBank();
    } on ApiError {
      // biarkan
    }
  }

  Future<void> _muatBank() async {
    try {
      final b = await api.loadBanks();
      banks
        ..clear()
        ..addAll(b);
      notifyListeners();
    } on ApiError {
      // biarkan
    }
  }

  /// Menyimpan berita. [id] null berarti berita baru.
  Future<void> saveNews({
    String? id,
    required String judul,
    required String ringkas,
    required List<String> isi,
  }) async {
    try {
      await api.adminSaveNews(
        id: id,
        judul: judul,
        ringkas: ringkas,
        isi: isi,
      );
      await _muatBerita();
    } on ApiError {
      // biarkan
    }
  }

  Future<void> deleteNews(String id) async {
    try {
      await api.adminDeleteNews(id);
      await _muatBerita();
    } on ApiError {
      // biarkan
    }
  }

  Future<void> _muatBerita() async {
    try {
      final home = await api.loadHome();
      news
        ..clear()
        ..addAll(home.news);
      notifyListeners();
    } on ApiError {
      // biarkan
    }
  }

  /// Keputusan admin atas satu dispute.
  Future<void> adminDecideDispute(
    String id, {
    required String status,
    required String adminNote,
  }) =>
      api.adminDecideDispute(id, status: status, adminNote: adminNote);

  /// Isi awal sebelum server merespons, dan fallback saat offline: bank,
  /// berita, notaris (fitur belum ke server), dan kamus.
  void _seedKonten() {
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
