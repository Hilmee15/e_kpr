import 'package:flutter/material.dart';

import '../../core/models.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../../core/whatsapp.dart';
import 'notaris.dart';
import '../../widgets/common.dart';
import 'start_case.dart';

/// Tab Status: pengajuan dan tahapannya, disusun seperti lacak paket.
class TrackingTab extends StatelessWidget {
  const TrackingTab({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const PageAppBar('Status Pengajuan'),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final kprCase = store.myCase;
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            children: [
              if (kprCase == null)
                _BelumAdaPengajuan()
              else ...[
                _Ringkasan(kprCase),
                const SizedBox(height: 16),
                _Linimasa(kprCase),
                const SizedBox(height: 14),
                if (kprCase.selesai)
                  const _Selesai()
                else
                  ..._berjalan(context, kprCase),
              ],
            ],
          );
        },
      ),
    );
  }

  List<Widget> _berjalan(BuildContext context, KprCase kprCase) {
    return [
      _NotarySection(kprCase),
      const SizedBox(height: 6),
      Center(
        child: TextButton.icon(
          onPressed: store.advanceStage,
          icon: const Icon(Icons.fast_forward_outlined, size: 16),
          label: const Text('Mode demo: lanjut ke tahap berikutnya'),
        ),
      ),
      const SizedBox(height: 8),
      const _CatatanHukum(),
    ];
  }
}

class _BelumAdaPengajuan extends StatelessWidget {
  const _BelumAdaPengajuan();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 40, left: 8, right: 8),
      child: Column(
        children: [
          const Icon(Icons.route_outlined, size: 44, color: Ek.ink2),
          const SizedBox(height: 16),
          const Text(
            'Belum ada pengajuan',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          const Text(
            'Mulai pengajuan KPR untuk memantau setiap tahapnya di sini.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12.5, color: Ek.ink2, height: 1.55),
          ),
          const SizedBox(height: 20),
          BigButton(
            'Mulai Pengajuan',
            onTap: () => showStartCaseSheet(context),
          ),
        ],
      ),
    );
  }
}

class _Ringkasan extends StatelessWidget {
  const _Ringkasan(this.kprCase);

  final KprCase kprCase;

  @override
  Widget build(BuildContext context) {
    final selesai = kprCase.selesai
        ? kprCase.stages.length
        : kprCase.stageIndex;
    return CardX(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${jenisKprLabel[kprCase.jenis] ?? 'KPR'}: ${kprCase.rumah}',
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'No. ${kprCase.ref}. Dimulai ${kprCase.mulai}. $selesai dari ${kprCase.stages.length} tahap selesai.',
            style: const TextStyle(fontSize: 11.5, color: Ek.ink2, height: 1.5),
          ),
        ],
      ),
    );
  }
}

class _Linimasa extends StatelessWidget {
  const _Linimasa(this.kprCase);

  final KprCase kprCase;

  @override
  Widget build(BuildContext context) {
    final stages = kprCase.stages;
    return CardX(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
      child: Column(
        children: [
          for (final (i, tahap) in stages.indexed)
            _Tahap(
              tahap: tahap,
              nomor: i + 1,
              terakhir: i == stages.length - 1,
              status: i < kprCase.stageIndex
                  ? _StatusTahap.selesai
                  : (i == kprCase.stageIndex
                        ? _StatusTahap.berjalan
                        : _StatusTahap.berikutnya),
            ),
        ],
      ),
    );
  }
}

enum _StatusTahap { berikutnya, berjalan, selesai }

class _Tahap extends StatelessWidget {
  const _Tahap({
    required this.tahap,
    required this.nomor,
    required this.terakhir,
    required this.status,
  });

  final Stage tahap;
  final int nomor;
  final bool terakhir;
  final _StatusTahap status;

  @override
  Widget build(BuildContext context) {
    final selesai = status == _StatusTahap.selesai;
    final berjalan = status == _StatusTahap.berjalan;
    final perluNotaris =
        berjalan &&
        nomor - 1 >= indexTahapNotaris &&
        store.activeCase?.notaryId == null;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 18,
            child: Column(
              children: [
                Container(
                  width: 18,
                  height: 18,
                  decoration: BoxDecoration(
                    color: status == _StatusTahap.berikutnya
                        ? Ek.surface
                        : Ek.pink,
                    border: Border.all(
                      color: status == _StatusTahap.berikutnya
                          ? Ek.line
                          : Ek.pink,
                      width: 2,
                    ),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: selesai
                      ? const Icon(Icons.check, size: 10, color: Colors.white)
                      : null,
                ),
                if (!terakhir)
                  Expanded(
                    child: Container(
                      width: 1.4,
                      color: selesai ? Ek.pink : Ek.line,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: terakhir ? 12 : 22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'TAHAP ${nomor.toString().padLeft(2, '0')}',
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.8,
                            color: berjalan ? Ek.pinkInk : Ek.ink2,
                          ),
                        ),
                      ),
                      if (berjalan)
                        const Stamp('Berjalan', color: Ek.pinkInk)
                      else if (tahap.tanggal != null)
                        Text(
                          tahap.tanggal!,
                          style: const TextStyle(
                            fontSize: 10.5,
                            color: Ek.ink2,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    tahap.nama,
                    style: TextStyle(
                      fontSize: 13.5,
                      height: 1.35,
                      fontWeight: status == _StatusTahap.berikutnya
                          ? FontWeight.w500
                          : FontWeight.w700,
                      color: status == _StatusTahap.berikutnya
                          ? Ek.ink2
                          : Ek.ink,
                    ),
                  ),
                  if (berjalan) ...[
                    const SizedBox(height: 9),
                    Container(
                      padding: const EdgeInsets.all(11),
                      decoration: BoxDecoration(
                        color: Ek.surface,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Ek.line),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          IntrinsicHeight(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Container(
                                  width: 3,
                                  decoration: BoxDecoration(
                                    color: Ek.pink,
                                    borderRadius: BorderRadius.circular(2),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    tahap.keterangan,
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      height: 1.55,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (perluNotaris) ...[
                            const SizedBox(height: 10),
                            ActionPill(
                              'Pilih notaris',
                              outlined: true,
                              onTap: () =>
                                  push(context, const NotaryListScreen()),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NotarySection extends StatelessWidget {
  const _NotarySection(this.kprCase);

  final KprCase kprCase;

  @override
  Widget build(BuildContext context) {
    final notary = kprCase.notaryId == null
        ? null
        : store.notaryById(kprCase.notaryId!);
    return CardX(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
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
                    notary?.inisial ?? '?',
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
                      notary?.nama ?? 'Belum memilih notaris',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      notary == null
                          ? 'Notaris mengurus cek sertifikat sampai balik nama.'
                          : 'Notaris pengajuanmu.',
                      style: const TextStyle(
                        fontSize: 11,
                        color: Ek.ink2,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerLeft,
            child: notary == null
                ? ActionPill(
                    'Cari notaris',
                    outlined: true,
                    icon: Icons.search,
                    onTap: () => push(context, const NotaryListScreen()),
                  )
                : ActionPill(
                    'Konsultasi WhatsApp',
                    icon: Icons.chat_bubble_outline,
                    onTap: () => bukaWhatsApp(
                      store.myNotary!.whatsapp,
                      'Selamat pagi, saya ingin konsultasi KPR.',
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _Selesai extends StatelessWidget {
  const _Selesai();

  @override
  Widget build(BuildContext context) {
    return CardX(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Stamp('Selesai', color: Ek.ok),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Semua tahap selesai. Sertifikat sudah terbit atas namamu.',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          BigButton(
            'Mulai Pengajuan Baru',
            outlined: true,
            onTap: () => showStartCaseSheet(context),
          ),
        ],
      ),
    );
  }
}

class _CatatanHukum extends StatelessWidget {
  const _CatatanHukum();

  @override
  Widget build(BuildContext context) {
    return const CardX(
      padding: EdgeInsets.all(12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline, size: 16, color: Ek.ink2),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Menurut UU Jabatan Notaris, akta ditandatangani di hadapan notaris. '
              'Aplikasi ini hanya memantau prosesnya sampai tahap itu.',
              style: TextStyle(fontSize: 11, color: Ek.ink2, height: 1.6),
            ),
          ),
        ],
      ),
    );
  }
}
