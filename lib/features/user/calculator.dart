import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';

/// Kalkulator KPR: angsuran bulanan, rincian biaya di awal, penghasilan yang
/// dibutuhkan, dan rekomendasi produk bank untuk kombinasi yang diisi.
/// Semua masukan bebas diisi karena harga, DP, tenor, dan bunga tiap orang
/// berbeda; hasil dihitung ulang seketika saat mengetik.
class CalculatorScreen extends StatefulWidget {
  const CalculatorScreen({super.key, this.initialBunga});

  /// Bunga awal, misalnya dari produk yang dipilih di beranda.
  final double? initialBunga;

  @override
  State<CalculatorScreen> createState() => _CalculatorScreenState();
}

class _CalculatorScreenState extends State<CalculatorScreen> {
  /// Asumsi biaya di awal, mengikuti catatan fitur: BPHTB 5% dari harga
  /// rumah, fee notaris 1%, provisi bank 1% dari pokok, PNBP balik nama
  /// Rp 250 ribu.
  static const _pnbp = 250000;

  late final _hargaCtrl = TextEditingController(text: ribuan('750000000'));
  final _dpCtrl = TextEditingController(text: '20');
  final _tenorCtrl = TextEditingController(text: '15');
  late final _bungaCtrl = TextEditingController(
    text: '${widget.initialBunga ?? 8.5}'.replaceAll('.', ','),
  );

  // Nilai efektif terakhir yang valid; dipakai menghitung hasil selagi
  // pemakai mengetik, sehingga layar tidak pernah kosong.
  int _hargaDipilih = 750000000;
  int _dpDipilih = 20;
  int _tenorDipilih = 15;
  late double _bungaDipilih = widget.initialBunga ?? 8.5;

  String? _errHarga;
  String? _errDp;
  String? _errTenor;
  String? _errBunga;

  @override
  void dispose() {
    for (final c in [_hargaCtrl, _dpCtrl, _tenorCtrl, _bungaCtrl]) {
      c.dispose();
    }
    super.dispose();
  }

  void _ubahHarga(String teks) {
    final digits = hanyaAngka(teks);
    final berformat = ribuan(digits);
    if (berformat != teks) {
      _hargaCtrl.value = TextEditingValue(
        text: berformat,
        selection: TextSelection.collapsed(offset: berformat.length),
      );
    }
    setState(() {
      if (digits.isEmpty) {
        _errHarga = 'Isi harga rumah dulu.';
        return;
      }
      final v = int.tryParse(digits);
      if (v == null || v < 1 || v > 100000000000) {
        _errHarga = 'Harga Rp 1 sampai 100 miliar.';
        return;
      }
      _errHarga = null;
      _hargaDipilih = v;
    });
  }

  void _ubahDp(String teks) {
    final v = int.tryParse(teks);
    setState(() {
      if (v == null || v < 0 || v > 90) {
        _errDp = 'DP 0 sampai 90%.';
        return;
      }
      _errDp = null;
      _dpDipilih = v;
    });
  }

  void _ubahTenor(String teks) {
    final v = int.tryParse(teks);
    setState(() {
      if (v == null || v < 1 || v > 30) {
        _errTenor = 'Tenor 1 sampai 30 tahun.';
        return;
      }
      _errTenor = null;
      _tenorDipilih = v;
    });
  }

  void _ubahBunga(String teks) {
    final v = double.tryParse(teks.replaceAll(',', '.'));
    setState(() {
      if (v == null || v <= 0 || v > 50) {
        _errBunga = 'Bunga 0,1 sampai 50%.';
        return;
      }
      _errBunga = null;
      _bungaDipilih = v;
    });
  }

  @override
  Widget build(BuildContext context) {
    final dpNominal = _hargaDipilih * _dpDipilih ~/ 100;
    final pokok = (_hargaDipilih - dpNominal).toDouble();
    final angsuran = anuitas(pokok, _bungaDipilih, _tenorDipilih);
    final bphtb = 0.05 * _hargaDipilih;
    final notaris = 0.01 * _hargaDipilih;
    final provisi = 0.01 * pokok;

    return Scaffold(
      appBar: const PageAppBar('Kalkulator KPR'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        children: [
          FieldGroup(
            title: 'Harga rumah',
            controller: _hargaCtrl,
            headerValue: fmtJt(_hargaDipilih),
            error: _errHarga,
            prefix: 'Rp',
            onChanged: _ubahHarga,
          ),
          FieldGroup(
            title: 'Uang muka (DP)',
            controller: _dpCtrl,
            headerValue: '$_dpDipilih%',
            error: _errDp,
            suffix: '%',
            onChanged: _ubahDp,
          ),
          FieldGroup(
            title: 'Tenor',
            controller: _tenorCtrl,
            headerValue: '$_tenorDipilih thn',
            error: _errTenor,
            suffix: 'thn',
            onChanged: _ubahTenor,
          ),
          FieldGroup(
            title: 'Bunga fixed',
            controller: _bungaCtrl,
            headerValue: '${pctID(_bungaDipilih)}%',
            error: _errBunga,
            suffix: '%',
            decimal: true,
            onChanged: _ubahBunga,
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Ek.navy,
              borderRadius: BorderRadius.circular(Ek.radius),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'ANGSURAN BULANAN',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1,
                    color: Colors.white70,
                  ),
                ),
                const SizedBox(height: 6),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    fmtIDR(angsuran),
                    style: const TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      letterSpacing: -0.5,
                    ),
                  ),
                ),
                Text(
                  'per bulan, $_tenorDipilih tahun, bunga ${pctID(_bungaDipilih)}%',
                  style: const TextStyle(fontSize: 12, color: Colors.white70),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          CardX(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 14),
            child: Column(
              children: [
                _Baris('Uang muka ($_dpDipilih%)', dpNominal),
                _Baris('BPHTB (5% harga)', bphtb),
                _Baris('Fee notaris (1%)', notaris),
                _Baris('Provisi bank (1% pokok)', provisi),
                const _Baris('PNBP balik nama', _pnbp),
                const Divider(),
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Expanded(
                        child: Text(
                          'Total biaya di awal',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Flexible(
                        child: Text(
                          fmtIDR(dpNominal + bphtb + notaris + provisi + _pnbp),
                          textAlign: TextAlign.right,
                          style: const TextStyle(
                            fontSize: 16.5,
                            fontWeight: FontWeight.w800,
                            color: Ek.pinkInk,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          const SampleDataNote(
            'Estimasi, bukan penawaran. Asumsi: BPHTB 5% dari harga rumah, fee notaris 1%, provisi bank 1% dari pokok pinjaman, PNBP Rp 250 ribu. '
            'BPHTB sebenarnya dihitung dari NJOP dan bisa berbeda.',
          ),
          const SizedBox(height: 10),
          CardX(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.balance_outlined, size: 17, color: Ek.pink),
                const SizedBox(width: 10),
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      style: const TextStyle(
                        fontSize: 12,
                        color: Ek.ink2,
                        height: 1.5,
                      ),
                      children: [
                        const TextSpan(
                          text:
                              'Agar rasio angsuran aman (sekitar 32%), penghasilanmu minimal ',
                        ),
                        TextSpan(
                          text: '${fmtIDR(angsuran / 0.32)} per bulan',
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            color: Ek.ink,
                          ),
                        ),
                        const TextSpan(text: '.'),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SectionTitle('Rekomendasi produk'),
          _Recommendations(pokok: pokok, tenor: _tenorDipilih),
          const SizedBox(height: 6),
          const SampleDataNote(
            'Diurutkan dari angsuran paling ringan. Bunga masih data contoh dan bisa diubah admin.',
          ),
        ],
      ),
    );
  }
}

class _Baris extends StatelessWidget {
  const _Baris(this.label, this.nilai);

  final String label;
  final num nilai;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12.5,
                color: Ek.ink2,
                height: 1.4,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Flexible(
            child: Text(
              fmtIDR(nilai),
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Recommendations extends StatelessWidget {
  const _Recommendations({required this.pokok, required this.tenor});

  final double pokok;
  final int tenor;

  @override
  Widget build(BuildContext context) {
    final recs = store.productRecommendations(pokok: pokok, tenor: tenor);
    if (recs.isEmpty) return const EmptyNote('Belum ada produk bank.');
    return CardX(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        children: [
          for (final (i, rec) in recs.indexed) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              rec.product.nama,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            if (i == 0)
                              const Stamp('Terbaik', color: Ek.pinkInk),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          rec.bank.nama,
                          style: const TextStyle(fontSize: 11, color: Ek.ink2),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        'fix ${pctID(rec.product.bunga, 2)}%',
                        style: const TextStyle(fontSize: 11, color: Ek.ink2),
                      ),
                      Text(
                        fmtIDR(rec.angsuran),
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (i != recs.length - 1) const Divider(indent: 14, endIndent: 14),
          ],
        ],
      ),
    );
  }
}
