import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../core/models.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';
import '../../widgets/house_art.dart';
import 'calculator.dart';
import 'glossary.dart';
import 'kelayakan.dart';
import 'news.dart';
import 'notifications.dart';
import 'search.dart';
import 'start_case.dart';

/// Tab Eksplor: sapaan, Ajakan menghitung estimasi, pencarian, aksi cepat,
/// pengajuan, rekomendasi produk, dan kabar KPR.
class HomeTab extends StatelessWidget {
  const HomeTab({super.key, required this.onOpenStatus});

  /// Dipanggil saat pengguna ingin membuka tab Status.
  final VoidCallback onOpenStatus;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final kprCase = store.myCase;
          final judulPengajuan = switch (kprCase) {
            null => 'Pengajuan',
            KprCase(selesai: true) => 'Pengajuan terakhir',
            _ => 'Pengajuan aktif',
          };
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            children: [
              const _Header(),
              const SizedBox(height: 16),
              const _Banner(),
              const SizedBox(height: 14),
              _SearchPill(),
              const SizedBox(height: 16),
              const _QuickActions(),
              SectionTitle(judulPengajuan),
              if (kprCase == null)
                _StartCard(onStart: () => showStartCaseSheet(context))
              else
                _CaseCard(
                  kprCase: kprCase,
                  onOpenStatus: onOpenStatus,
                  onStart: () => showStartCaseSheet(context),
                ),
              const SectionTitle('Rekomendasi Produk KPR'),
              const _ProductRail(),
              SectionTitle(
                'Kabar KPR',
                action: 'Lihat semua',
                onAction: () => push(context, const NewsListScreen()),
              ),
              for (final item in store.news.take(2)) _NewsCard(item),
              if (store.news.isEmpty) const EmptyNote('Belum ada berita.'),
              const SizedBox(height: 16),
              const SampleDataNote(
                'Produk bank, notaris, dan berita di aplikasi ini masih data contoh.',
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    final u = store.user;
    if (u == null) return const SizedBox.shrink();
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.only(top: 14),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Halo, ${u.nama.trim().split(RegExp(r'\s+')).first}',
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    u.verified
                        ? 'Identitas terverifikasi'
                        : (u.verifying
                              ? 'Verifikasi sedang diperiksa'
                              : 'Belum verifikasi identitas'),
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: u.verified ? Ek.ok : Ek.warn,
                    ),
                  ),
                ],
              ),
            ),
            Semantics(
              label: 'Notifikasi',
              button: true,
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () => push(context, const NotificationsScreen()),
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: IconBadge(
                    icon: Icons.notifications_outlined,
                    count: store.unreadCount,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Ek.navy,
        borderRadius: BorderRadius.circular(Ek.radius),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Mau beli rumah tapi bingung mulai dari mana?',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Hitung angsuran, biaya notaris, dan pajaknya sejak awal.',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 14),
                FilledButton(
                  onPressed: () => push(context, const CalculatorScreen()),
                  child: const Text('Hitung Estimasi'),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          const SizedBox(width: 84, height: 84, child: _BannerHouse()),
        ],
      ),
    );
  }
}

/// Ilustrasi rumah di banner, digambar langsung agar tidak perlu berkas gambar.
class _BannerHouse extends StatelessWidget {
  const _BannerHouse();

  @override
  Widget build(BuildContext context) {
    return const CustomPaint(painter: _BannerHousePainter());
  }
}

class _BannerHousePainter extends CustomPainter {
  const _BannerHousePainter();

  static const _langit = Color(0xFF22334E);
  static const _tanah = Color(0xFF1B2942);
  static const _dinding = Color(0xFFF6F7FA);
  static const _atap = Color(0xFF0F1929);
  static const _kaca = Color(0xFF8FA5B8);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    canvas.drawRect(Offset.zero & size, Paint()..color = _langit);
    canvas.drawRect(
      Rect.fromLTWH(w * 0.14, h * 0.44, w * 0.5, h * 0.4),
      Paint()..color = _dinding,
    );
    canvas.drawRect(
      Rect.fromLTWH(w * 0.64, h * 0.56, w * 0.24, h * 0.28),
      Paint()..color = _dinding,
    );
    canvas.drawRect(
      Rect.fromLTWH(w * 0.11, h * 0.38, w * 0.56, h * 0.08),
      Paint()..color = _atap,
    );
    canvas.drawRect(
      Rect.fromLTWH(w * 0.62, h * 0.51, w * 0.28, h * 0.06),
      Paint()..color = _atap,
    );
    canvas.drawRect(
      Rect.fromLTWH(w * 0.2, h * 0.52, w * 0.12, h * 0.12),
      Paint()..color = _kaca,
    );
    canvas.drawRect(
      Rect.fromLTWH(w * 0.4, h * 0.52, w * 0.12, h * 0.12),
      Paint()..color = _kaca,
    );
    canvas.drawRect(
      Rect.fromLTWH(w * 0.31, h * 0.62, w * 0.1, h * 0.22),
      Paint()..color = Ek.pink,
    );
    canvas.drawRect(
      Rect.fromLTWH(0, h * 0.84, w, h * 0.16),
      Paint()..color = _tanah,
    );
  }

  @override
  bool shouldRepaint(covariant _BannerHousePainter oldDelegate) => false;
}

class _SearchPill extends StatelessWidget {
  const _SearchPill();

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => push(context, const GlobalSearchScreen()),
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: Ek.surface,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: Ek.line),
        ),
        child: const Row(
          children: [
            Icon(Icons.search, size: 18, color: Ek.ink2),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'Cari istilah, berita, notaris…',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 13, color: Ek.ink2),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickActions extends StatelessWidget {
  const _QuickActions();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _QuickAction(
          icon: Icons.calculate_outlined,
          label: 'Kalkulator',
          onTap: () => push(context, const CalculatorScreen()),
        ),
        _QuickAction(
          icon: Icons.fact_check_outlined,
          label: 'Kelayakan',
          onTap: () => push(context, const KelayakanScreen()),
        ),
        _QuickAction(
          icon: Icons.receipt_long_outlined,
          label: 'Biaya & Pajak',
          onTap: () => push(context, const CalculatorScreen()),
        ),
        _QuickAction(
          icon: Icons.menu_book_outlined,
          label: 'Kamus',
          onTap: () => push(context, const GlossaryScreen()),
        ),
      ],
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
          child: Column(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: Ek.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Ek.line),
                ),
                child: Icon(icon, size: 22, color: Ek.pink),
              ),
              const SizedBox(height: 8),
              Text(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StartCard extends StatelessWidget {
  const _StartCard({required this.onStart});

  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    return CardX(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Belum ada pengajuan',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          const Text(
            'Mulai pengajuan KPR, unggah dokumen, pilih notaris, lalu pantau setiap tahapnya dari sini.',
            style: TextStyle(fontSize: 12.5, color: Ek.ink2, height: 1.5),
          ),
          const SizedBox(height: 14),
          FilledButton(
            onPressed: onStart,
            child: const Text('Mulai Pengajuan'),
          ),
        ],
      ),
    );
  }
}

class _CaseCard extends StatelessWidget {
  const _CaseCard({
    required this.kprCase,
    required this.onOpenStatus,
    required this.onStart,
  });

  final KprCase kprCase;
  final VoidCallback onOpenStatus;

  /// Hanya dipakai bila pengajuan sudah selesai.
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final c = kprCase;
    final tahap = c.tahapBerjalan;
    final notary = c.notaryId == null ? null : store.notaryById(c.notaryId!);
    return CardX(
      padding: EdgeInsets.zero,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(Ek.radius - 1),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            InkWell(
              onTap: onOpenStatus,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: const BoxDecoration(
                      color: Ek.navy,
                      borderRadius: BorderRadius.vertical(
                        top: Radius.circular(Ek.radius),
                      ),
                      border: Border(top: BorderSide(color: Ek.pink, width: 3)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${c.selesai ? 'SELESAI' : 'PENGAJUAN AKTIF'} · ${c.ref}',
                          style: const TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1,
                            color: Colors.white70,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          '${jenisKprLabel[c.jenis] ?? 'KPR'}: ${c.rumah}',
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _StageSegments(
                          selesai: c.stageIndex,
                          total: c.stages.length,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          tahap == null
                              ? 'Semua tahap selesai.'
                              : 'Tahap ${c.stageIndex + 1} dari ${c.stages.length}: ${tahap.nama}',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          notary == null
                              ? 'Belum memilih notaris.'
                              : 'Notaris: ${notary.nama}',
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: Ek.ink2,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Dimulai ${c.mulai}',
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: Ek.ink2,
                          ),
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          'Lihat status',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            color: Ek.pinkInk,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (c.selesai)
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                child: BigButton(
                  'Mulai Pengajuan Baru',
                  outlined: true,
                  onTap: onStart,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _StageSegments extends StatelessWidget {
  const _StageSegments({required this.selesai, required this.total});

  final int selesai;
  final int total;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < total; i++)
          Expanded(
            child: Container(
              height: 4,
              margin: EdgeInsets.only(right: i == total - 1 ? 0 : 4),
              decoration: BoxDecoration(
                color: i < selesai ? Ek.pink : Ek.bg,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
      ],
    );
  }
}

class _ProductRail extends StatelessWidget {
  const _ProductRail();

  @override
  Widget build(BuildContext context) {
    final recs = store
        .productRecommendations(pokok: 600000000, tenor: 20)
        .take(6)
        .toList();
    if (recs.isEmpty) return const EmptyNote('Belum ada produk bank.');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 244,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: recs.length,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (context, i) =>
                _ProductCard(rec: recs[i], variant: i % 3),
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Contoh pinjaman Rp 600 juta dengan tenor 20 tahun. Bunga masih data contoh.',
          style: TextStyle(fontSize: 11, color: Ek.ink2, height: 1.5),
        ),
      ],
    );
  }
}

class _ProductCard extends StatelessWidget {
  const _ProductCard({required this.rec, required this.variant});

  final ProductRec rec;
  final int variant;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 188,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Ek.surface,
        borderRadius: BorderRadius.circular(Ek.radius),
        border: Border.all(color: Ek.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              HouseArt(variant: variant, radius: 0),
              Positioned(
                top: 8,
                left: 8,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: Ek.surface,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    'fix ${pctID(rec.product.bunga, 2)}%',
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: Ek.pinkInk,
                    ),
                  ),
                ),
              ),
            ],
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    rec.product.nama,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    rec.bank.nama,
                    style: const TextStyle(fontSize: 11, color: Ek.ink2),
                  ),
                  const SizedBox(height: 8),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'mulai ${fmtIDR(rec.angsuran)}/bln',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: Ek.pinkInk,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: ActionPill(
                      'Hitung Cicilan',
                      onTap: () => push(
                        context,
                        CalculatorScreen(initialBunga: rec.product.bunga),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NewsCard extends StatelessWidget {
  const _NewsCard(this.item);

  final NewsItem item;

  @override
  Widget build(BuildContext context) {
    return CardX(
      child: InkWell(
        onTap: () => push(context, NewsDetailScreen(item)),
        borderRadius: BorderRadius.circular(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const IconBadge(
                  icon: Icons.newspaper_outlined,
                  bg: Ek.bg,
                  color: Ek.ink,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    item.tanggal.toUpperCase(),
                    style: const TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: Ek.ink2,
                      letterSpacing: 0.4,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              item.judul,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              item.ringkas,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12, color: Ek.ink2, height: 1.5),
            ),
          ],
        ),
      ),
    );
  }
}
