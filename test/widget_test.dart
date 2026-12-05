import 'package:e_kpr/core/format.dart';
import 'package:e_kpr/core/models.dart';
import 'package:e_kpr/core/store.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // Konten seed tampil sebelum server merespons dan tetap dipakai saat
  // offline, jadi isi awalnya harus lengkap.
  test('seed konten publik terisi', () {
    final s = AppStore.I;
    expect(s.banks, isNotEmpty);
    expect(s.news, isNotEmpty);
    expect(s.kamus, isNotEmpty);
    expect(s.notaries, isNotEmpty);
    for (final b in s.banks) {
      expect(b.produk, isNotEmpty);
    }
  });

  test('rekomendasi produk terurut dari angsuran termurah', () {
    final s = AppStore.I;
    final recs = s.productRecommendations(pokok: 300000000, tenor: 15);
    expect(recs, isNotEmpty);
    for (var i = 1; i < recs.length; i++) {
      expect(recs[i].angsuran, greaterThanOrEqualTo(recs[i - 1].angsuran));
    }
  });

  test('anuitas sesuai rumus angsuran bulanan', () {
    final angsuran = anuitas(600000000, 8.5, 180);
    expect(angsuran, greaterThan(0));
    // total pembayaran selalu lebih besar dari pokok karena bunga
    expect(angsuran * 180, greaterThan(600000000));
  });

  test('kpr case lokal tandai selesai setelah tahap terakhir', () {
    final c = KprCase(
      ownerId: 'u1',
      ref: 'KPR-2612-0001',
      jenis: 'secondary',
      rumah: 'Citra Garden',
      notaryId: null,
      mulai: tanggalPanjang(DateTime(2026, 12, 1)),
      stageIndex: 0,
      stages: [
        for (final (nama, keterangan) in tahapanPengajuan)
          Stage(nama: nama, keterangan: keterangan),
      ],
    );
    expect(c.selesai, isFalse);
    c.stageIndex = tahapanPengajuan.length;
    expect(c.selesai, isTrue);
    expect(c.tahapBerjalan, isNull);
  });
}
