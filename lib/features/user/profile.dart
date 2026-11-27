import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../core/models.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';
import '../auth/login.dart';
import 'notifications.dart';
import 'profile_edit.dart';
import 'verify.dart';

/// Tab Profil: identitas akun, akses ke data pribadi, dan keluar.
class ProfileTab extends StatelessWidget {
  const ProfileTab({super.key});

  void _keluar(BuildContext context) {
    store.logout();
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  void _bukaKeamanan(BuildContext context) {
    showSheet<void>(
      context,
      (_) => const SheetBody(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Keamanan & privasi',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
            ),
            SizedBox(height: 14),
            _Poin(
              judul: 'Keadaan sekarang',
              isi:
                  'Aplikasi ini masih prototype frontend. Data hanya ada di memori perangkat '
                  'dan hilang saat aplikasi ditutup.',
            ),
            _Poin(
              judul: 'Rencana perlindungan data',
              isi:
                  'Backend akan mengenkripsi data saat disimpan dan dikirim, serta membatasi '
                  'akses sesuai peran: nasabah, notaris, dan admin.',
            ),
            _Poin(
              judul: 'Dasar hukum',
              isi:
                  'UU No. 27 Tahun 2022 tentang Pelindungan Data Pribadi mengatur pemrosesan '
                  'data pribadi, termasuk data yang dipakai untuk KPR.',
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const PageAppBar('Profil'),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final u = store.user;
          if (u == null) return const SizedBox.shrink();
          final penghasilan = u.penghasilan > 0
              ? '${fmtJt(u.penghasilan)} per bulan'
              : 'belum diisi';
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            children: [
              _KartuIdentitas(u),
              const SizedBox(height: 12),
              CardX(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                child: Column(
                  children: [
                    _Menu(
                      icon: Icons.person_outline,
                      judul: 'Data pribadi',
                      keterangan: 'Nama, nomor HP, email, alamat',
                      onTap: () => push(context, const ProfileEditScreen()),
                    ),
                    const Divider(indent: 12, endIndent: 12),
                    _Menu(
                      icon: Icons.work_outline,
                      judul: 'Pekerjaan & penghasilan',
                      keterangan:
                          '${u.pekerjaan.isEmpty ? 'Pekerjaan belum diisi' : u.pekerjaan}, $penghasilan',
                      onTap: () => push(context, const WorkEditScreen()),
                    ),
                    const Divider(indent: 12, endIndent: 12),
                    _Menu(
                      icon: Icons.notifications_outlined,
                      judul: 'Notifikasi',
                      keterangan: 'Perkembangan pengajuan dan dokumenmu',
                      onTap: () => push(context, const NotificationsScreen()),
                      belumDibaca: store.unreadCount,
                    ),
                    const Divider(indent: 12, endIndent: 12),
                    _Menu(
                      icon: Icons.shield_outlined,
                      judul: 'Keamanan & privasi',
                      keterangan: 'Keadaan data dan rencana perlindungannya',
                      onTap: () => _bukaKeamanan(context),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              CardX(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: _Menu(
                  icon: Icons.logout,
                  judul: 'Keluar',
                  keterangan: 'Kembali ke layar masuk',
                  onTap: () => _keluar(context),
                  berbahaya: true,
                  chevron: false,
                ),
              ),
              const SizedBox(height: 18),
              const Center(
                child: Text(
                  'E-KPR 1.0.0, prototype frontend',
                  style: TextStyle(
                    fontSize: 10.5,
                    color: Ek.ink2,
                    letterSpacing: 0.3,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _KartuIdentitas extends StatelessWidget {
  const _KartuIdentitas(this.user);

  final UserProfile user;

  @override
  Widget build(BuildContext context) {
    final Widget status;
    if (user.verified) {
      status = const Stamp('Terverifikasi e-KTP', color: Ek.ok);
    } else if (user.verifying) {
      status = const Stamp('Verifikasi diperiksa', color: Ek.warn);
    } else {
      status = ActionPill(
        'Verifikasi sekarang',
        outlined: true,
        onTap: () => push(context, const VerifyScreen()),
      );
    }
    return CardX(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: Ek.pinkSoft,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Center(
              child: Text(
                user.inisial,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: Ek.pinkInk,
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user.nama,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${user.hp} · ${user.email}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    color: Ek.ink2,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 8),
                status,
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Menu extends StatelessWidget {
  const _Menu({
    required this.icon,
    required this.judul,
    required this.keterangan,
    required this.onTap,
    this.belumDibaca = 0,
    this.berbahaya = false,
    this.chevron = true,
  });

  final IconData icon;
  final String judul;
  final String keterangan;
  final VoidCallback onTap;
  final int belumDibaca;
  final bool berbahaya;
  final bool chevron;

  @override
  Widget build(BuildContext context) {
    final warna = berbahaya ? Ek.bad : Ek.pink;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        child: Row(
          children: [
            IconBadge(icon: icon, color: warna, bg: Ek.bg, count: belumDibaca),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    judul,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: berbahaya ? Ek.bad : Ek.ink,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    keterangan,
                    style: const TextStyle(
                      fontSize: 11,
                      color: Ek.ink2,
                      height: 1.45,
                    ),
                  ),
                ],
              ),
            ),
            if (chevron) ...[
              const SizedBox(width: 4),
              const Icon(Icons.chevron_right, size: 18, color: Ek.ink2),
            ],
          ],
        ),
      ),
    );
  }
}

class _Poin extends StatelessWidget {
  const _Poin({required this.judul, required this.isi});

  final String judul;
  final String isi;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            judul,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 2),
          Text(
            isi,
            style: const TextStyle(
              fontSize: 12.5,
              color: Ek.ink2,
              height: 1.55,
            ),
          ),
        ],
      ),
    );
  }
}
