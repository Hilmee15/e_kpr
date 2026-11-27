import 'package:flutter/material.dart';

import '../../core/models.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';
import 'notaris.dart';

/// Profil notaris beserta ulasannya.
class NotaryDetailScreen extends StatelessWidget {
  const NotaryDetailScreen(this.notary, {super.key});

  final Notary notary;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const PageAppBar('Profil Notaris'),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) => ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          children: [
            NotaryCard(
              notary: notary,
              header: 'Profil notaris',
              highlighted: store.activeCase?.notaryId == notary.id,
            ),
            const SectionTitle('Ulasan'),
            const SampleDataNote(
              'Ulasan di bawah ini data contoh untuk mencoba fitur ini.',
            ),
            const SizedBox(height: 10),
            if (notary.ulasan.isEmpty)
              const EmptyNote(
                'Belum ada ulasan untuk notaris ini.',
                padding: EdgeInsets.symmetric(vertical: 20),
              )
            else
              CardX(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 2,
                ),
                child: Column(
                  children: [
                    for (final (i, r) in notary.ulasan.indexed) ...[
                      _Ulasan(r),
                      if (i != notary.ulasan.length - 1) const Divider(),
                    ],
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Ulasan extends StatelessWidget {
  const _Ulasan(this.review);

  final Review review;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                review.nama,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                '★' * review.rating,
                style: const TextStyle(
                  fontSize: 11,
                  color: Ek.pinkInk,
                  letterSpacing: 1,
                ),
              ),
              Text(
                review.tanggal,
                style: const TextStyle(fontSize: 10.5, color: Ek.ink2),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            review.isi,
            style: const TextStyle(fontSize: 12, color: Ek.ink2, height: 1.55),
          ),
        ],
      ),
    );
  }
}
