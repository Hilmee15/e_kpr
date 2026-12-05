import 'package:flutter/material.dart';

import '../../core/models.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';
import '../auth/login.dart';
import 'banks.dart';
import 'disputes.dart';
import 'news.dart';
import 'users.dart';

/// Panel admin dengan drawer: Dashboard, Kelola User, Kelola Bank, Kelola Berita.
class AdminShell extends StatefulWidget {
  const AdminShell({
    super.key,
    this.initialPage = 0,
    this.bukaDrawerSaatMulai = false,
  });

  /// Halaman awal; dipakai pengujian untuk membuka halaman tertentu langsung.
  final int initialPage;

  /// True bila drawer harus terbuka saat pertama tampil.
  final bool bukaDrawerSaatMulai;

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  static const _halaman = [
    (judul: 'Dashboard', ikon: Icons.dashboard_outlined),
    (judul: 'Kelola User', ikon: Icons.people_outline),
    (judul: 'Kelola Bank', ikon: Icons.account_balance_outlined),
    (judul: 'Kelola Berita', ikon: Icons.newspaper_outlined),
    (judul: 'Kelola Komplain', ikon: Icons.support_agent_outlined),
  ];

  final _kunciScaffold = GlobalKey<ScaffoldState>();
  late int _aktif = widget.initialPage;

  @override
  void initState() {
    super.initState();
    store.adminRefresh();
    if (widget.bukaDrawerSaatMulai) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _kunciScaffold.currentState?.openDrawer();
      });
    }
  }

  void _bukaHalaman(int i) {
    Navigator.of(context).pop();
    setState(() => _aktif = i);
  }

  void _keluar() {
    store.logout();
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final admin = store.user;
    return Scaffold(
      appBar: PageAppBar(_halaman[_aktif].judul),
      drawer: Drawer(
        backgroundColor: Ek.surface,
        child: SafeArea(
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                child: Row(
                  children: [
                    IconBadge(
                      icon: Icons.admin_panel_settings_outlined,
                      color: Colors.white,
                      bg: Ek.pink,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            admin?.nama ?? 'Admin',
                            style: const TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const Text(
                            'Panel admin',
                            style: TextStyle(fontSize: 10.5, color: Ek.ink2),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              for (final (i, h) in _halaman.indexed)
                ListTile(
                  key: Key('menu-$i'),
                  leading: Icon(h.ikon, color: i == _aktif ? Ek.pink : Ek.ink2),
                  title: Text(
                    h.judul,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: i == _aktif
                          ? FontWeight.w800
                          : FontWeight.w600,
                      color: i == _aktif ? Ek.pinkInk : Ek.ink,
                    ),
                  ),
                  selected: i == _aktif,
                  selectedTileColor: Ek.pinkSoft,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 20),
                  onTap: () => _bukaHalaman(i),
                ),
              const Divider(height: 1),
              ListTile(
                key: const Key('menu-keluar'),
                leading: const Icon(Icons.logout, color: Ek.bad),
                title: const Text(
                  'Keluar',
                  style: TextStyle(
                    color: Ek.bad,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 20),
                onTap: _keluar,
              ),
            ],
          ),
        ),
      ),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) => IndexedStack(
          index: _aktif,
          children: const [
            AdminDashboard(),
            AdminUsersPage(),
            AdminBanksPage(),
            AdminNewsPage(),
            AdminDisputesPage(),
          ],
        ),
      ),
    );
  }
}

/// Ringkasan jumlah dan antrean verifikasi identitas.
class AdminDashboard extends StatelessWidget {
  const AdminDashboard({super.key});

  @override
  Widget build(BuildContext context) {
    final nasabah = store.nasabah;
    final menunggu = nasabah.where((u) => !u.verified).toList();
    final jumlahProduk = store.banks.fold<int>(
      0,
      (jumlah, b) => jumlah + b.produk.length,
    );
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: StatTile(
                  value: '${nasabah.length}',
                  label: 'Nasabah terdaftar',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: StatTile(
                  value: '${store.pengajuanAktif}',
                  label: 'Pengajuan aktif',
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: StatTile(value: '$jumlahProduk', label: 'Produk bank'),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: StatTile(
                  value: '${store.news.length}',
                  label: 'Berita terbit',
                ),
              ),
            ],
          ),
        ),
        const SectionTitle('Menunggu verifikasi'),
        if (menunggu.isEmpty)
          const CardX(
            child: EmptyNote(
              'Tidak ada nasabah yang menunggu verifikasi.',
              padding: EdgeInsets.symmetric(vertical: 12),
            ),
          )
        else
          CardX(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
            child: Column(
              children: [
                for (final (i, u) in menunggu.indexed) ...[
                  _Antrean(u),
                  if (i != menunggu.length - 1) const Divider(),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

class _Antrean extends StatelessWidget {
  const _Antrean(this.user);

  final UserProfile user;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const IconBadge(icon: Icons.person_outline, color: Ek.pink, bg: Ek.bg),
        const SizedBox(width: 12),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user.nama,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  user.hp,
                  style: const TextStyle(fontSize: 11, color: Ek.ink2),
                ),
                const SizedBox(height: 2),
                Text(
                  user.verifying ? 'Sedang diperiksa' : 'Belum mengirim e-KTP',
                  style: const TextStyle(fontSize: 11, color: Ek.ink2),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),
        ActionPill(
          'Verifikasi',
          onTap: () async {
            final pesan = ScaffoldMessenger.of(context);
            await store.verifyUser(user.id);
            pesan.showSnackBar(
              SnackBar(content: Text('${user.nama} diverifikasi.')),
            );
          },
        ),
      ],
    );
  }
}
