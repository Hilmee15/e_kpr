import 'api_client.dart';
import 'format.dart';
import 'models.dart';

/// Endpoint backend + penerjemahan JSON ke model aplikasi, tanpa state.
/// Semua fungsi melempar [ApiError] berisi pesan siap tampil saat gagal.
class Api {
  Api(this.c);

  final ApiClient c;

  // Akun

  Future<({String token, UserProfile user})> login(
    String email,
    String password,
  ) async {
    final d = await c.post('/api/auth/login', {
      'email': email.trim(),
      'password': password,
    }) as Map<String, dynamic>;
    final user = _userRingkas(d['user']);
    final token = d['token'] as String;
    return (token: token, user: user);
  }

  Future<({String token, UserProfile user})> register({
    required String nama,
    required String email,
    required String hp,
    required String password,
  }) async {
    final d = await c.post('/api/auth/register', {
      'nama': nama.trim(),
      'email': email.trim(),
      'hp': hp.trim(),
      'password': password,
    }) as Map<String, dynamic>;
    final user = _userRingkas(d['user']);
    final token = d['token'] as String;
    return (token: token, user: user);
  }

  /// Minta token reset sandi. Mode dev server mengembalikan token langsung;
  /// deployment sungguhan mengirim lewat email sehingga kembalian null.
  Future<String?> requestReset(String email) async {
    final d = await c.post('/api/auth/forgot', {'email': email.trim()});
    return d is Map ? d['resetToken'] as String? : null;
  }

  Future<void> resetPassword(String token, String password) =>
      c.post('/api/auth/reset', {'token': token, 'password': password});

  // Konten publik

  /// Isi halaman muka: berita, kamus, dan bank dalam satu panggilan. Key
  /// response server: artikel, istilah, bank.
  Future<({List<NewsItem> news, List<GlossTerm> kamus, List<Bank> banks})>
      loadHome() async {
    final d = await c.get('/api/home') as Map<String, dynamic>;
    return (
      news: ((d['artikel'] as List?) ?? const []).map(_news).toList(),
      kamus: ((d['istilah'] as List?) ?? const []).map(_term).toList(),
      banks: ((d['bank'] as List?) ?? const []).map(_bank).toList(),
    );
  }

  Future<List<Bank>> loadBanks() async =>
      ((await c.get('/api/banks') as List?) ?? const []).map(_bank).toList();

  /// Akun ringkas dari payload login/registrasi.
  UserProfile _userRingkas(dynamic raw) {
    final d = raw as Map<String, dynamic>;
    return UserProfile(
      id: '${d['id']}',
      nama: d['nama'] as String,
      email: d['email'] as String,
      hp: d['hp'] as String? ?? '',
      isAdmin: d['role'] == 'admin',
    );
  }

  NewsItem _news(dynamic raw) {
    final d = raw as Map<String, dynamic>;
    return NewsItem(
      id: '${d['id']}',
      tanggal: d['tanggal'] as String? ?? '',
      judul: d['judul'] as String,
      ringkas: d['ringkas'] as String,
      isi: (d['isi'] as List?)?.cast<String>() ?? const [],
    );
  }

  GlossTerm _term(dynamic raw) {
    final d = raw as Map<String, dynamic>;
    return GlossTerm(istilah: d['istilah'] as String, arti: d['arti'] as String);
  }

  Bank _bank(dynamic raw) {
    final d = raw as Map<String, dynamic>;
    return Bank(
      id: '${d['id']}',
      nama: d['nama'] as String,
      alamat: d['alamat'] as String? ?? '',
      produk: ((d['produk'] as List?) ?? const [])
          .map((p) => BankProduct(
                id: '${p['id']}',
                nama: p['nama'] as String,
                bunga: (p['bunga'] as num).toDouble(),
                tenorMax: (p['tenorMax'] as num).toInt(),
              ))
          .toList(),
    );
  }

  // Profil

  Future<UserProfile> profile() async {
    final d = await c.get('/api/me/profile') as Map<String, dynamic>;
    return UserProfile(
      id: '${d['id']}',
      nama: d['nama'] as String,
      email: d['email'] as String,
      hp: d['hp'] as String,
      isAdmin: d['role'] == 'admin',
      alamat: d['alamat'] as String? ?? '',
      pekerjaan: d['pekerjaan'] as String? ?? '',
      penghasilan: (d['penghasilan'] as num?)?.toInt() ?? 0,
      pengeluaran: (d['pengeluaran'] as num?)?.toInt() ?? 0,
    );
  }

  Future<void> updateProfile({
    required String nama,
    required String email,
    required String hp,
    required String alamat,
    required String pekerjaan,
    required int penghasilan,
    required int pengeluaran,
  }) async {
    await c.put('/api/me/profile', {
      'nama': nama.trim(),
      'email': email.trim(),
      'hp': hp.trim(),
      'alamat': alamat.trim(),
      'pekerjaan': pekerjaan.trim(),
      'penghasilan': penghasilan,
      'pengeluaran': pengeluaran,
    });
  }

  // Verifikasi identitas

  /// "belum" | "menunggu" | "lolos" | "ditolak".
  Future<String> verificationStatus() async {
    final d = await c.get('/api/me/verification');
    return d is Map ? d['status'] as String? ?? 'belum' : 'belum';
  }

  Future<void> submitVerification({
    required String ktpPath,
    required String selfiePath,
  }) {
    return c.upload('/api/me/verification', filePaths: {
      'ktp': ktpPath,
      'selfie': selfiePath,
    });
  }

  // Pengajuan dan dokumen

  /// Pengajuan terakhir beserta dokumennya, atau null bila belum ada.
  Future<({KprCase kasus, List<DocItem> dokumen})?> myCase() async {
    final list = await c.get('/api/me/cases') as List?;
    if (list == null || list.isEmpty) return null;
    final d = list.first as Map<String, dynamic>;
    final detail = await c.get('/api/me/cases/${d['id']}');
    return _case(detail as Map<String, dynamic>);
  }

  ({KprCase kasus, List<DocItem> dokumen}) _case(Map<String, dynamic> d) {
    final stage = (d['stage'] as num?)?.toInt() ?? 1;
    final selesai = d['selesai'] == true;
    final kasus = KprCase(
      ownerId: '',
      ref: d['ref'] as String? ?? '',
      jenis: d['jenis'] as String,
      rumah: d['rumah'] as String,
      notaryId: null,
      mulai: tanggalPanjang(DateTime.tryParse(d['createdAt'] as String? ?? '') ??
          DateTime.now()),
      stageIndex: selesai ? tahapanPengajuan.length : (stage - 1).clamp(0, 6),
      stages: [
        for (final (nama, keterangan) in tahapanPengajuan)
          Stage(nama: nama, keterangan: keterangan),
      ],
    );
    final dokumen = ((d['dokumen'] as List?) ?? const []).map(_doc).toList();
    return (kasus: kasus, dokumen: dokumen);
  }

  DocItem _doc(dynamic raw) {
    final d = raw as Map<String, dynamic>;
    final url = d['fileUrl'] as String? ?? '';
    return DocItem(
      nama: d['nama'] as String,
      status: switch (d['status']) {
        'menunggu' => DocStatus.menunggu,
        'lolos' => DocStatus.lolos,
        'ditolak' => DocStatus.ditolak,
        _ => DocStatus.belum,
      },
      berkas: url.isEmpty ? null : url.split('/').last,
      catatan: (d['adminNote'] as String?)?.isEmpty == true
          ? null
          : d['adminNote'] as String?,
    );
  }

  /// Unggah berkas untuk satu slot dokumen pada pengajuan.
  Future<void> uploadDoc({
    required String caseId,
    required String docId,
    required String filePath,
  }) {
    return c.upload('/api/me/cases/$caseId/documents/$docId', filePaths: {
      'file': filePath,
    });
  }

  Future<void> startCase({required String jenis, required String rumah}) =>
      c.post('/api/me/cases', {'jenis': jenis, 'rumah': rumah.trim()});

  // Notifikasi

  Future<List<NotifItem>> notifications() async {
    final list = (await c.get('/api/me/notifications') as List?) ?? const [];
    return list.map((raw) {
      final d = raw as Map<String, dynamic>;
      final waktu = DateTime.tryParse(d['createdAt'] as String? ?? '');
      return NotifItem(
        id: '${d['id']}',
        judul: d['judul'] as String,
        isi: d['isi'] as String,
        waktu:
            waktu == null ? '' : '${tanggalSingkat(waktu)}, ${jamStamp(waktu)}',
        dibaca: d['dibaca'] == true,
      );
    }).toList();
  }

  Future<void> markNotifRead(String id) =>
      c.patch('/api/me/notifications/$id/read', null);

  // Admin

  Future<List<UserProfile>> adminUsers() async {
    final d = await c.get('/api/admin/users?size=100') as Map<String, dynamic>;
    return (d['users'] as List).map((raw) {
      final u = raw as Map<String, dynamic>;
      return UserProfile(
        id: '${u['id']}',
        nama: u['nama'] as String,
        email: u['email'] as String,
        hp: u['hp'] as String,
      );
    }).toList();
  }

  Future<void> adminDeleteUser(String id) => c.delete('/api/admin/users/$id');

  Future<void> adminEditUser(
    String id, {
    required String nama,
    required String email,
    required String hp,
  }) =>
      c.patch('/api/admin/users/$id', {
        'nama': nama.trim(),
        'email': email.trim(),
        'hp': hp.trim(),
      });

  /// Daftar verifikasi berstatus menunggu, dengan email pemiliknya.
  Future<List<({String id, String email, String status})>>
      adminVerifications() async {
    final list = (await c.get('/api/admin/verifications') as List?) ?? const [];
    return list.map((raw) {
      final d = raw as Map<String, dynamic>;
      return (
        id: '${d['id']}',
        email: d['userEmail'] as String,
        status: d['status'] as String,
      );
    }).toList();
  }

  Future<void> adminDecideVerification(
    String id, {
    required String status,
    String? note,
  }) =>
      c.patch('/api/admin/verifications/$id', {
        'status': status,
        'adminNote': note ?? '',
      });

  Future<void> adminSetStage(String caseId, {required int stage}) =>
      c.patch('/api/admin/cases/$caseId/stage', {
        'stage': stage,
        'selesai': stage >= 7,
      });

  Future<int> adminActiveCases() async {
    final list = (await c.get('/api/admin/cases') as List?) ?? const [];
    return list.where((c) => c['selesai'] != true).length;
  }

  // Admin: bank dan konten

  Future<void> adminAddBank({required String nama, required String alamat}) =>
      c.post('/api/admin/banks', {'nama': nama.trim(), 'alamat': alamat.trim()});

  Future<void> adminUpdateBank(
    String id, {
    required String nama,
    required String alamat,
  }) =>
      c.put('/api/admin/banks/$id', {
        'nama': nama.trim(),
        'alamat': alamat.trim(),
      });

  Future<void> adminDeleteBank(String id) => c.delete('/api/admin/banks/$id');

  Future<void> adminSaveProduct(
    String bankId, {
    String? productId,
    required String nama,
    required double bunga,
    required int tenorMax,
  }) {
    final body = {
      'nama': nama.trim(),
      'bunga': bunga,
      'tenorMax': tenorMax,
    };
    return productId == null
        ? c.post('/api/admin/banks/$bankId/products', body)
        : c.put('/api/admin/banks/$bankId/products/$productId', body);
  }

  Future<void> adminDeleteProduct(String bankId, String productId) =>
      c.delete('/api/admin/banks/$bankId/products/$productId');

  Future<void> adminSaveNews({
    String? id,
    required String judul,
    required String ringkas,
    required List<String> isi,
  }) {
    final body = {
      'judul': judul.trim(),
      'ringkas': ringkas.trim(),
      'isi': isi,
    };
    return id == null
        ? c.post('/api/admin/articles', body)
        : c.put('/api/admin/articles/$id', body);
  }

  Future<void> adminDeleteNews(String id) =>
      c.delete('/api/admin/articles/$id');

  // Admin: dispute

  Future<List<DisputeItem>> adminDisputes() async {
    final list = (await c.get('/api/admin/disputes') as List?) ?? const [];
    return list.map((raw) {
      final d = raw as Map<String, dynamic>;
      return DisputeItem(
        id: '${d['id']}',
        userNama: d['userNama'] as String? ?? '',
        caseRef: d['caseRef'] as String? ?? '',
        subjek: d['subjek'] as String,
        isi: d['isi'] as String,
        status: d['status'] as String,
        adminNote: d['adminNote'] as String? ?? '',
      );
    }).toList();
  }

  Future<void> adminDecideDispute(
    String id, {
    required String status,
    required String adminNote,
  }) =>
      c.patch('/api/admin/disputes/$id', {
        'status': status,
        'adminNote': adminNote,
      });
}
