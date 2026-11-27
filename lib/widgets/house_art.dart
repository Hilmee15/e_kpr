import 'package:flutter/material.dart';

import '../core/theme.dart';

/// Ilustrasi rumah flat sebagai pengganti foto (tetap jalan offline).
/// Tiga varian palet deterministik agar kartu tidak identik semua.
class HouseArt extends StatelessWidget {
  const HouseArt({super.key, this.variant = 0, this.radius = 14});
  final int variant;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.vertical(top: Radius.circular(radius)),
      child: SizedBox(
        height: 96,
        width: double.infinity,
        child: CustomPaint(painter: _HousePainter(variant % 3)),
      ),
    );
  }
}

class _HousePainter extends CustomPainter {
  _HousePainter(this.variant);
  final int variant;

  static const skies = [
    Color(0xFFE8EEF5),
    Color(0xFFF2EAE0),
    Color(0xFFE6EFF0),
  ];
  static const walls = [
    Color(0xFFFBFBFD),
    Color(0xFFFAF4EA),
    Color(0xFFF6FAF9),
  ];
  static const accents = [Ek.pink, Ek.navy, Color(0xFF7A6A55)];

  @override
  void paint(Canvas canvas, Size size) {
    final sky = Paint()..color = skies[variant];
    canvas.drawRect(Offset.zero & size, sky);

    final ground = Paint()..color = Colors.black.withValues(alpha: 0.05);
    canvas.drawRect(
      Rect.fromLTWH(0, size.height * 0.82, size.width, size.height * 0.18),
      ground,
    );

    final w = size.width;
    final h = size.height;
    final wall = Paint()..color = walls[variant];
    final dark = Paint()..color = const Color(0xFF26313F);
    final accent = Paint()..color = accents[variant];
    final glass = Paint()..color = const Color(0xFF9FB4C4);

    // rumah utama
    final body = Rect.fromLTWH(w * 0.30, h * 0.46, w * 0.42, h * 0.36);
    canvas.drawRect(body, wall);

    // sayap kanan lebih rendah
    final wing = Rect.fromLTWH(w * 0.72, h * 0.58, w * 0.20, h * 0.24);
    canvas.drawRect(wing, wall);

    // atap datar
    canvas.drawRect(
      Rect.fromLTWH(w * 0.27, h * 0.40, w * 0.48, h * 0.07),
      dark,
    );
    canvas.drawRect(
      Rect.fromLTWH(w * 0.70, h * 0.53, w * 0.24, h * 0.06),
      dark,
    );

    // jendela
    canvas.drawRect(
      Rect.fromLTWH(w * 0.35, h * 0.54, w * 0.10, h * 0.10),
      glass,
    );
    canvas.drawRect(
      Rect.fromLTWH(w * 0.52, h * 0.54, w * 0.10, h * 0.10),
      glass,
    );
    canvas.drawRect(
      Rect.fromLTWH(w * 0.76, h * 0.63, w * 0.09, h * 0.08),
      glass,
    );

    // pintu beraksen
    canvas.drawRect(
      Rect.fromLTWH(w * 0.44, h * 0.64, w * 0.08, h * 0.18),
      accent,
    );

    // pohon kecil
    canvas.drawCircle(
      Offset(w * 0.16, h * 0.62),
      w * 0.055,
      Paint()..color = const Color(0xFFBFDCC5),
    );
    canvas.drawRect(
      Rect.fromLTWH(w * 0.152, h * 0.66, w * 0.016, h * 0.14),
      Paint()..color = const Color(0xFF9A8B74),
    );

    // matahari pucat
    canvas.drawCircle(
      Offset(w * 0.86, h * 0.18),
      w * 0.045,
      Paint()..color = Colors.white.withValues(alpha: 0.75),
    );
  }

  @override
  bool shouldRepaint(covariant _HousePainter old) => old.variant != variant;
}
