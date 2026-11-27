import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';

/// Kalkulator KPR: angsuran bulanan, rincian biaya di awal, penghasilan yang
/// dibutuhkan, dan rekomendasi produk bank untuk kombinasi yang dipilih.
class CalculatorScreen extends StatefulWidget {
  const CalculatorScreen({super.key, this.initialBunga});

  /// Bunga awal, misalnya dari produk yang dipilih di beranda.
  final double? initialBunga;

  @override
  State<CalculatorScreen> createState() => _CalculatorScreenState();
}

class _CalculatorScreenState extends State<CalculatorScreen> {
  static const _harga = <(int, String)>[
    (500000000, '500 jt'),
    (750000000, '750 jt'),
    (1000000000, '1 M'),
    (1500000000, '1,5 M'),
  ];
  static const _dp = [
    (10, '10%'),
    (15, '15%'),
    (20, '20%'),
    (25, '25%'),
    (30, '30%'),
  ];
  static const _tenor = [(10, '10 thn'), (15, '15 thn'), (20, '20 thn')];
  static const _bunga = [(7.5, '7,5%'), (8.5, '8,5%'), (9.5, '9,5%')];

  /// Asumsi biaya di awal, mengikuti catatan fitur: BPHTB 5% dari harga
  /// rumah, fee notaris 1%, provisi bank 1% dari pokok, PNBP balik nama
  /// Rp 250 ribu.
  static const _pnbp = 250000;

  int _hargaDipilih = 750000000;
  int _dpDipilih = 20;
  int _tenorDipilih = 15;
  late double _bungaDipilih = widget.initialBunga ?? 8.5;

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
          _ChipGroup(
            title: 'Harga rumah',
            options: _harga,
            current: _hargaDipilih,
            format: (v) => fmtJt(v),
            onPick: (v) => setState(() => _hargaDipilih = v.toInt()),
          ),
          _ChipGroup(
            title: 'Uang muka (DP)',
            options: _dp,
            current: _dpDipilih,
            format: (v) => '$v%',
            onPick: (v) => setState(() => _dpDipilih = v.toInt()),
          ),
          _ChipGroup(
            title: 'Tenor',
            options: _tenor,
            current: _tenorDipilih,
            format: (v) => '$v thn',
            onPick: (v) => setState(() => _tenorDipilih = v.toInt()),
          ),
          _ChipGroup(
            title: 'Bunga fixed',
            options: _bunga,
            current: _bungaDipilih,
            format: (v) => pctID(v.toDouble()),
            onPick: (v) => setState(() => _bungaDipilih = v.toDouble()),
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

class _ChipGroup extends StatelessWidget {
  const _ChipGroup({
    required this.title,
    required this.options,
    required this.current,
    required this.format,
    required this.onPick,
  });

  final String title;
  final List<(num, String)> options;
  final num current;
  final String Function(num) format;
  final ValueChanged<num> onPick;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Text(
                  title.toUpperCase(),
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                    color: Ek.ink2,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                format(current),
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: Ek.pinkInk,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final (nilai, label) in options)
                PillChip(
                  label: label,
                  selected: nilai == current,
                  onTap: () => onPick(nilai),
                ),
            ],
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
