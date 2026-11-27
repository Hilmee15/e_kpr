import 'package:flutter/material.dart';

import '../../core/models.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';

/// Kamus istilah KPR: pencarian dan kartu istilah yang bisa dibuka.
class GlossaryScreen extends StatefulWidget {
  const GlossaryScreen({super.key});

  @override
  State<GlossaryScreen> createState() => _GlossaryScreenState();
}

class _GlossaryScreenState extends State<GlossaryScreen> {
  String _kataKunci = '';

  @override
  Widget build(BuildContext context) {
    final k = _kataKunci.trim().toLowerCase();
    final hasil = store.kamus
        .where(
          (t) =>
              t.istilah.toLowerCase().contains(k) ||
              t.arti.toLowerCase().contains(k),
        )
        .toList();
    return Scaffold(
      appBar: const PageAppBar('Kamus Istilah KPR'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          TextField(
            onChanged: (v) => setState(() => _kataKunci = v),
            decoration: pillField(
              hint: 'Cari istilah… (mis. SP3K)',
              icon: const Icon(Icons.search, size: 19, color: Ek.ink2),
            ),
          ),
          const SizedBox(height: 12),
          if (hasil.isEmpty)
            EmptyNote(
              'Istilah "$_kataKunci" belum ada. Coba kata lain, misalnya "SP3K".',
            )
          else
            for (final t in hasil) _Istilah(t),
        ],
      ),
    );
  }
}

class _Istilah extends StatelessWidget {
  const _Istilah(this.term);

  final GlossTerm term;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: Ek.surface,
        borderRadius: BorderRadius.circular(Ek.radius),
        border: Border.all(color: Ek.line),
      ),
      child: ExpansionTile(
        shape: const Border(),
        collapsedShape: const Border(),
        title: Text(
          term.istilah,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
        ),
        iconColor: Ek.ink2,
        collapsedIconColor: Ek.ink2,
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              term.arti,
              style: const TextStyle(
                fontSize: 12.5,
                color: Ek.ink2,
                height: 1.65,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
