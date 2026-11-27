import 'dart:math';

import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';

/// Cek awal kelayakan kredit dari rasio angsuran terhadap penghasilan.
class KelayakanScreen extends StatefulWidget {
  const KelayakanScreen({super.key});

  @override
  State<KelayakanScreen> createState() => _KelayakanScreenState();
}

/// Hasil perhitungan beserta putusannya.
typedef _Hasil = ({
  int tenor,
  double angsuran,
  double rasio,
  int sisa,
  Color warna,
  String putusan,
  String penjelasan,
  String saran,
});

class _KelayakanScreenState extends State<KelayakanScreen> {
  static const _harga = <(int, String)>[
    (500000000, '500 jt'),
    (750000000, '750 jt'),
    (1000000000, '1 M'),
  ];
  static const _dp = [(10, '10%'), (15, '15%'), (20, '20%'), (25, '25%')];
  static const _tenor = [(10, '10 thn'), (15, '15 thn'), (20, '20 thn')];

  /// Asumsi perhitungan: bunga tetap, batas rasio aman, dan batas rasio maksimal.
  static const _bunga = 8.5;
  static const _rasioAman = 0.30;
  static const _rasioMaks = 0.35;

  final _penghasilan = TextEditingController();
  final _pengeluaran = TextEditingController();
  int _hargaDipilih = 750000000;
  int _dpDipilih = 20;
  int _tenorDipilih = 15;
  _Hasil? _hasil;
  bool _penghasilanKosong = false;

  @override
  void initState() {
    super.initState();
    final u = store.user;
    if (u == null) return;
    if (u.penghasilan > 0) _penghasilan.text = u.penghasilan.toString();
    if (u.pengeluaran > 0) _pengeluaran.text = u.pengeluaran.toString();
  }

  @override
  void dispose() {
    _penghasilan.dispose();
    _pengeluaran.dispose();
    super.dispose();
  }

  /// Persentase DP yang membuat rasio angsuran turun ke sekitar 32%.
  int _dpAgarAman(int penghasilan) {
    final i = _bunga / 100 / 12;
    final n = _tenorDipilih * 12;
    final pokokMaks = 0.32 * penghasilan * (1 - pow(1 + i, -n)) / i;
    return ((1 - pokokMaks / _hargaDipilih) * 100).ceil();
  }

  void _hitung() {
    final penghasilan = int.tryParse(hanyaAngka(_penghasilan.text)) ?? 0;
    if (penghasilan <= 0) {
      setState(() {
        _hasil = null;
        _penghasilanKosong = true;
      });
      return;
    }
    final pengeluaran = int.tryParse(hanyaAngka(_pengeluaran.text)) ?? 0;
    final pokok = _hargaDipilih * (1 - _dpDipilih / 100);
    final angsuran = anuitas(pokok, _bunga, _tenorDipilih);
    final rasio = angsuran / penghasilan;
    final sisa = penghasilan - pengeluaran - angsuran.round();
    final dp = _dpAgarAman(penghasilan);

    final _Hasil hasil;
    if (rasio <= _rasioAman) {
      hasil = (
        tenor: _tenorDipilih,
        angsuran: angsuran,
        rasio: rasio,
        sisa: sisa,
        warna: Ek.ok,
        putusan: 'Layak',
        penjelasan:
            'Rasio angsuranmu sehat. Bank umumnya nyaman dengan profil seperti ini.',
        saran: 'Pertahankan posisi ini, dan sisihkan ruang untuk dana darurat.',
      );
    } else if (rasio <= _rasioMaks) {
      hasil = (
        tenor: _tenorDipilih,
        angsuran: angsuran,
        rasio: rasio,
        sisa: sisa,
        warna: Ek.warn,
        putusan: 'Perlu DP lebih besar',
        penjelasan:
            'Rasio angsuranmu ada di zona 30% sampai 35%. Masih bisa, tetapi tipis.',
        saran: dp <= _dpDipilih
            ? 'Naikkan sedikit DP untuk memberi ruang aman.'
            : 'Naikkan DP ke sekitar $dp% agar rasio turun ke kisaran 32%.',
      );
    } else {
      hasil = (
        tenor: _tenorDipilih,
        angsuran: angsuran,
        rasio: rasio,
        sisa: sisa,
        warna: Ek.bad,
        putusan: 'Belum layak',
        penjelasan:
            'Rasio angsuranmu di atas 35% penghasilan. Bank besar kemungkinan menolak.',
        saran: dp > 60
            ? 'DP yang dibutuhkan lebih dari 60%, jadi pertimbangkan rumah yang lebih murah.'
            : 'Naikkan DP ke sekitar $dp%, atau pilih rumah yang lebih murah.',
      );
    }
    setState(() {
      _hasil = hasil;
      _penghasilanKosong = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final hasil = _hasil;
    return Scaffold(
      appBar: const PageAppBar('Cek Kelayakan'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        children: [
          const Text(
            'Bank menilai kelayakan dari rasio angsuran terhadap penghasilan, umumnya maksimal 30% sampai 35%.',
            style: TextStyle(fontSize: 12.5, color: Ek.ink2, height: 1.5),
          ),
          const SizedBox(height: 16),
          LabeledField(
            label: 'Penghasilan per bulan (Rp)',
            controller: _penghasilan,
            hint: 'contoh: 18500000',
            keyboard: TextInputType.number,
            error: _penghasilanKosong
                ? 'Isi dulu penghasilan per bulanmu.'
                : null,
          ),
          const SizedBox(height: 14),
          LabeledField(
            label: 'Pengeluaran rutin per bulan (Rp)',
            controller: _pengeluaran,
            hint: 'cicilan lain, sekolah, dan lainnya',
            keyboard: TextInputType.number,
          ),
          const SizedBox(height: 18),
          _pilihan(
            'Harga rumah',
            _harga,
            _hargaDipilih,
            (v) => _hargaDipilih = v,
          ),
          _pilihan('Uang muka (DP)', _dp, _dpDipilih, (v) => _dpDipilih = v),
          _pilihan('Tenor', _tenor, _tenorDipilih, (v) => _tenorDipilih = v),
          BigButton('Hitung kelayakan', onTap: _hitung),
          if (hasil != null) ...[const SizedBox(height: 16), _HasilCard(hasil)],
        ],
      ),
    );
  }

  Widget _pilihan(
    String judul,
    List<(int, String)> opsi,
    int dipilih,
    void Function(int) onPick,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            judul.toUpperCase(),
            style: const TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.8,
              color: Ek.ink2,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final (nilai, label) in opsi)
                PillChip(
                  label: label,
                  selected: nilai == dipilih,
                  onTap: () => setState(() => onPick(nilai)),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HasilCard extends StatelessWidget {
  const _HasilCard(this.hasil);

  final _Hasil hasil;

  @override
  Widget build(BuildContext context) {
    return CardX(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Stamp(hasil.putusan, color: hasil.warna),
                const SizedBox(height: 10),
                Text(
                  hasil.penjelasan,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  hasil.saran,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Ek.ink2,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Divider(),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 14),
            child: Column(
              children: [
                _Baris(
                  'Angsuran (bunga 8,5%, ${hasil.tenor} thn)',
                  fmtIDR(hasil.angsuran),
                ),
                _Baris(
                  'Rasio terhadap penghasilan',
                  '${pctID(hasil.rasio * 100)}%',
                ),
                _Baris(
                  'Sisa setelah angsuran dan pengeluaran',
                  fmtIDR(hasil.sisa),
                  warnaNilai: hasil.sisa < 0 ? Ek.bad : Ek.ink,
                ),
              ],
            ),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 0, 16, 14),
            child: SampleDataNote(
              'Angsuran dihitung dengan bunga tetap 8,5% sebagai asumsi.',
            ),
          ),
        ],
      ),
    );
  }
}

class _Baris extends StatelessWidget {
  const _Baris(this.label, this.nilai, {this.warnaNilai = Ek.ink});

  final String label;
  final String nilai;
  final Color warnaNilai;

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
              style: const TextStyle(fontSize: 12, color: Ek.ink2, height: 1.4),
            ),
          ),
          const SizedBox(width: 10),
          Flexible(
            child: Text(
              nilai,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
                color: warnaNilai,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
