import 'package:flutter/material.dart';

import '../../core/models.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';

class NewsListScreen extends StatelessWidget {
  const NewsListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const PageAppBar('Kabar KPR'),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) => ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          children: [
            if (store.news.isEmpty)
              const CardX(
                child: EmptyNote(
                  'Belum ada berita.',
                  padding: EdgeInsets.symmetric(vertical: 20),
                ),
              )
            else ...[
              const SampleDataNote(
                'Artikel di bawah masih data contoh. Admin bisa menambah, mengubah, dan menghapusnya.',
              ),
              const SizedBox(height: 10),
              for (final n in store.news) _NewsCard(n),
            ],
          ],
        ),
      ),
    );
  }
}

class _NewsCard extends StatelessWidget {
  const _NewsCard(this.berita);

  final NewsItem berita;

  @override
  Widget build(BuildContext context) {
    return CardX(
      child: InkWell(
        onTap: () => push(context, NewsDetailScreen(berita)),
        borderRadius: BorderRadius.circular(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              berita.tanggal.toUpperCase(),
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.6,
                color: Ek.ink2,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              berita.judul,
              style: const TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w800,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              berita.ringkas,
              style: const TextStyle(
                fontSize: 12,
                color: Ek.ink2,
                height: 1.55,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class NewsDetailScreen extends StatelessWidget {
  const NewsDetailScreen(this.berita, {super.key});

  final NewsItem berita;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const PageAppBar('Berita'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
        children: [
          Text(
            berita.tanggal.toUpperCase(),
            style: const TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.6,
              color: Ek.ink2,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            berita.judul,
            style: const TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.w800,
              height: 1.3,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 16),
          for (final paragraf in berita.isi) ...[
            Text(
              paragraf,
              style: const TextStyle(fontSize: 13.5, height: 1.75),
            ),
            const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }
}
