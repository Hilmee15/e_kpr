import 'package:flutter/material.dart';

import '../../core/store.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';
import 'glossary.dart';
import 'news.dart';
import 'notary_detail.dart';

/// Pencarian sekaligus di kamus istilah, kabar KPR, dan notaris.
class GlobalSearchScreen extends StatefulWidget {
  const GlobalSearchScreen({super.key});

  @override
  State<GlobalSearchScreen> createState() => _GlobalSearchScreenState();
}

class _GlobalSearchScreenState extends State<GlobalSearchScreen> {
  String _kataKunci = '';

  @override
  Widget build(BuildContext context) {
    final k = _kataKunci.trim().toLowerCase();
    final istilah = store.kamus
        .where(
          (t) =>
              t.istilah.toLowerCase().contains(k) ||
              t.arti.toLowerCase().contains(k),
        )
        .toList();
    final berita = store.news
        .where(
          (n) =>
              n.judul.toLowerCase().contains(k) ||
              n.ringkas.toLowerCase().contains(k),
        )
        .toList();
    final notaris = store.notaries
        .where(
          (n) =>
              n.nama.toLowerCase().contains(k) ||
              n.kota.toLowerCase().contains(k),
        )
        .toList();

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 4,
        title: TextField(
          autofocus: true,
          onChanged: (v) => setState(() => _kataKunci = v),
          decoration: pillField(
            hint: 'Cari istilah, berita, notaris…',
            icon: const Icon(Icons.search, size: 19, color: Ek.ink2),
          ),
        ),
      ),
      body: k.isEmpty
          ? const EmptyNote(
              'Ketik untuk mencari di kamus istilah, kabar KPR, dan daftar notaris.',
              padding: EdgeInsets.symmetric(vertical: 48, horizontal: 32),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              children: [
                if (istilah.isNotEmpty) ...[
                  const SectionTitle('Kamus istilah'),
                  _daftar(
                    istilah
                        .take(5)
                        .map(
                          (t) => _Baris(
                            t.istilah,
                            t.arti,
                            () => push(context, const GlossaryScreen()),
                          ),
                        ),
                  ),
                ],
                if (berita.isNotEmpty) ...[
                  const SectionTitle('Kabar KPR'),
                  _daftar(
                    berita
                        .take(3)
                        .map(
                          (n) => _Baris(
                            n.judul,
                            n.ringkas,
                            () => push(context, NewsDetailScreen(n)),
                          ),
                        ),
                  ),
                ],
                if (notaris.isNotEmpty) ...[
                  const SectionTitle('Notaris'),
                  _daftar(
                    notaris
                        .take(4)
                        .map(
                          (n) => _Baris(
                            n.nama,
                            n.kota,
                            () => push(context, NotaryDetailScreen(n)),
                          ),
                        ),
                  ),
                ],
                if (istilah.isEmpty && berita.isEmpty && notaris.isEmpty)
                  EmptyNote(
                    'Tidak ada hasil untuk "$_kataKunci".',
                    padding: const EdgeInsets.symmetric(
                      vertical: 48,
                      horizontal: 32,
                    ),
                  )
                else ...[
                  const SizedBox(height: 12),
                  const SampleDataNote(
                    'Berita dan notaris yang muncul masih data contoh.',
                  ),
                ],
              ],
            ),
    );
  }

  Widget _daftar(Iterable<Widget> baris) {
    return CardX(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(children: baris.toList()),
    );
  }
}

class _Baris extends StatelessWidget {
  const _Baris(this.judul, this.keterangan, this.onTap);

  final String judul;
  final String keterangan;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              judul,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 2),
            Text(
              keterangan,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11.5, color: Ek.ink2),
            ),
          ],
        ),
      ),
    );
  }
}
