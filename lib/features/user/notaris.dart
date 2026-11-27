import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../core/models.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../../core/whatsapp.dart';
import '../../widgets/common.dart';
import 'notary_detail.dart';
import 'start_case.dart';

/// Cari dan pilih notaris: pencarian, filter spesialisasi, dan urutan.
class NotaryListScreen extends StatefulWidget {
  const NotaryListScreen({super.key});

  @override
  State<NotaryListScreen> createState() => _NotaryListScreenState();
}

class _NotaryListScreenState extends State<NotaryListScreen> {
  static const _labelUrutan = {
    'km': 'Terdekat',
    'tarif': 'Tarif terendah',
    'rating': 'Rating tertinggi',
  };

  String _kataKunci = '';
  String _spesialis = 'Semua';
  String _urutan = 'km';

  bool _cocok(Notary n) {
    final k = _kataKunci.trim().toLowerCase();
    final cocokKata =
        k.isEmpty ||
        n.nama.toLowerCase().contains(k) ||
        n.kota.toLowerCase().contains(k);
    final cocokSpesialis =
        _spesialis == 'Semua' || n.spesialis.contains(_spesialis);
    return cocokKata && cocokSpesialis;
  }

  List<Notary> _hasil() {
    final hasil = store.notaries.where(_cocok).toList();
    hasil.sort(
      (a, b) => switch (_urutan) {
        'tarif' => a.tarif.compareTo(b.tarif),
        'rating' => b.rating.compareTo(a.rating),
        _ => a.km.compareTo(b.km),
      },
    );
    return hasil;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const PageAppBar('Cari Notaris'),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final idMilikSaya = store.activeCase?.notaryId;
          final milikSaya = idMilikSaya == null
              ? null
              : store.notaryById(idMilikSaya);
          final lainnya = _hasil().where((n) => n.id != idMilikSaya).toList();
          final spesialis = <String>{
            'Semua',
            for (final n in store.notaries) ...n.spesialis,
          };
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            children: [
              TextField(
                onChanged: (v) => setState(() => _kataKunci = v),
                decoration: pillField(
                  hint: 'Cari nama atau kota…',
                  icon: const Icon(Icons.search, size: 19, color: Ek.ink2),
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final s in spesialis)
                    PillChip(
                      label: s,
                      selected: _spesialis == s,
                      onTap: () => setState(() => _spesialis = s),
                    ),
                ],
              ),
              Align(alignment: Alignment.centerRight, child: _urutanMenu()),
              const SampleDataNote(
                'Profil, tarif, rating, dan ulasan notaris masih data contoh.',
              ),
              if (milikSaya != null) ...[
                const SizedBox(height: 10),
                NotaryCard(
                  notary: milikSaya,
                  header: 'Notaris pengajuanmu',
                  highlighted: true,
                ),
              ],
              const SizedBox(height: 10),
              if (lainnya.isEmpty)
                const EmptyNote(
                  'Tidak ada notaris yang cocok dengan pencarianmu.',
                  padding: EdgeInsets.symmetric(vertical: 20),
                )
              else
                CardX(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: Column(
                    children: [
                      for (final (i, n) in lainnya.indexed) ...[
                        _NotaryRow(n),
                        if (i != lainnya.length - 1) const Divider(),
                      ],
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _urutanMenu() {
    return PopupMenuButton<String>(
      tooltip: 'Urutkan notaris',
      initialValue: _urutan,
      position: PopupMenuPosition.under,
      onSelected: (v) => setState(() => _urutan = v),
      itemBuilder: (_) => const [
        PopupMenuItem(value: 'km', child: Text('Terdekat')),
        PopupMenuItem(value: 'tarif', child: Text('Tarif terendah')),
        PopupMenuItem(value: 'rating', child: Text('Rating tertinggi')),
      ],
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Urut: ${_labelUrutan[_urutan]}',
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: Ek.pinkInk,
              ),
            ),
            const SizedBox(width: 4),
            const Icon(Icons.expand_more, size: 16, color: Ek.pinkInk),
          ],
        ),
      ),
    );
  }
}

class _NotaryRow extends StatelessWidget {
  const _NotaryRow(this.notary);

  final Notary notary;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => push(context, NotaryDetailScreen(notary)),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: Ek.pinkSoft,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: Text(
                  notary.inisial,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: Ek.pinkInk,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    notary.nama,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${notary.kota}, ${pctID(notary.km)} km',
                    style: const TextStyle(fontSize: 11, color: Ek.ink2),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  pctID(notary.rating),
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  '${fmtRibu(notary.tarif)}/jam',
                  style: const TextStyle(fontSize: 10.5, color: Ek.ink2),
                ),
              ],
            ),
            const SizedBox(width: 2),
            const Icon(Icons.chevron_right, size: 18, color: Ek.ink2),
          ],
        ),
      ),
    );
  }
}

/// Kartu profil notaris beserta aksi yang berlaku untuk pengajuan yang
/// sedang berjalan.
class NotaryCard extends StatelessWidget {
  const NotaryCard({
    super.key,
    required this.notary,
    required this.header,
    this.highlighted = false,
  });

  final Notary notary;
  final String header;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final n = notary;
    final facts = <(String, String)>[
      ('Lokasi', '${n.kota}, ${pctID(n.km)} km'),
      ('Rating', '${pctID(n.rating)} dari ${n.ulasanCount} ulasan'),
      ('Spesialis', n.spesialis.join(', ')),
      ('Tarif', 'Konsultasi mulai ${fmtIDR(n.tarif)} per jam'),
    ];
    return CardX(
      padding: EdgeInsets.zero,
      borderColor: highlighted ? Ek.pink : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  header.toUpperCase(),
                  style: const TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1,
                    color: Ek.pinkInk,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  n.nama,
                  style: const TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w800,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Table(
              defaultVerticalAlignment: TableCellVerticalAlignment.top,
              columnWidths: const {
                0: IntrinsicColumnWidth(),
                1: FlexColumnWidth(),
              },
              children: [
                for (final (label, nilai) in facts)
                  TableRow(
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(right: 12, bottom: 8),
                        child: Text(
                          label.toUpperCase(),
                          style: const TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.7,
                            color: Ek.ink2,
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text(
                          nilai,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            height: 1.45,
                          ),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: SizedBox(
              width: double.infinity,
              child: ListenableBuilder(
                listenable: store,
                builder: (context, _) => _aksi(context),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _aksi(BuildContext context) {
    final kprCase = store.activeCase;
    if (kprCase == null) {
      return ActionPill(
        'Mulai pengajuan dulu',
        outlined: true,
        onTap: () => showStartCaseSheet(context),
      );
    }
    if (kprCase.notaryId == notary.id) {
      return ActionPill(
        'Konsultasi WhatsApp',
        icon: Icons.chat_bubble_outline,
        onTap: () => bukaWhatsApp(
          notary.whatsapp,
          'Selamat pagi ${store.user?.nama.split(' ').first}, saya ingin konsultasi KPR.',
        ),
      );
    }
    return ActionPill(
      'Pilih sebagai notaris',
      onTap: () {
        store.pickNotary(notary.id);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${notary.nama} kini menangani pengajuanmu.')),
        );
      },
    );
  }
}
