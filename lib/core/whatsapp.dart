import 'package:url_launcher/url_launcher.dart';

/// Membuka WhatsApp ke nomor [nomor] (format internasional tanpa plus)
/// dengan pesan pembuka [pesan]. Mengembalikan false bila WhatsApp tidak
/// terpasang atau tautan gagal dibuka.
Future<bool> bukaWhatsApp(String nomor, String pesan) async {
  final gabung = Uri.encodeFull(
    'https://wa.me/$nomor?text=${Uri.encodeComponent(pesan)}',
  );
  final uri = Uri.parse(gabung);
  return launchUrl(uri, mode: LaunchMode.externalApplication);
}
