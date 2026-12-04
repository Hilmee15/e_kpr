import 'dart:math';

const _bulan = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];

/// Rupiah dengan pemisah ribuan, misalnya Rp 5.908.437.
String fmtIDR(num nilai) {
  final dibulatkan = nilai.round();
  final digits = dibulatkan.abs().toString();
  final out = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) out.write('.');
    out.write(digits[i]);
  }
  return 'Rp ${dibulatkan < 0 ? '-' : ''}$out';
}

/// Rupiah singkat dalam juta, misalnya Rp 18,5 jt.
String fmtJt(num nilai) {
  final jt = nilai / 1e6;
  final teks = jt == jt.roundToDouble()
      ? jt.toStringAsFixed(0)
      : jt.toStringAsFixed(1);
  return 'Rp ${teks.replaceAll('.', ',')} jt';
}

/// Rupiah singkat dalam ribuan, misalnya Rp 250rb.
String fmtRibu(int nilai) => 'Rp ${nilai ~/ 1000}rb';

/// Desimal dengan koma, misalnya 8,5.
String pctID(double nilai, [int digit = 1]) =>
    nilai.toStringAsFixed(digit).replaceAll('.', ',');

/// Angsuran bulanan anuitas: pokok dikali suku bunga bulanan, dibagi
/// (1 - (1 + i) pangkat minus jumlah cicilan).
double anuitas(num pokok, double bungaPersen, int tahun) {
  final i = bungaPersen / 100 / 12;
  final n = tahun * 12;
  return pokok * i / (1 - pow(1 + i, -n));
}

String hanyaAngka(String teks) => teks.replaceAll(RegExp(r'\D'), '');

/// Angka dengan pemisah ribuan tanpa awalan, misalnya 750.000.000.
String ribuan(String digits) {
  final out = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) out.write('.');
    out.write(digits[i]);
  }
  return out.toString();
}

String jamStamp(DateTime waktu) {
  final jam = waktu.hour.toString().padLeft(2, '0');
  final menit = waktu.minute.toString().padLeft(2, '0');
  return '$jam.$menit';
}

String tanggalSingkat(DateTime waktu) =>
    '${waktu.day} ${_bulan[waktu.month - 1]}';

String tanggalPanjang(DateTime waktu) =>
    '${waktu.day} ${_bulan[waktu.month - 1]} ${waktu.year}';
