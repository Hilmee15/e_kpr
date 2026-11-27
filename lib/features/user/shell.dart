import 'package:flutter/material.dart';

import '../../core/theme.dart';
import 'home.dart';
import 'documents.dart';
import 'profile.dart';
import 'tracking.dart';

/// Shell nasabah dengan empat tab: Eksplor, Dokumen, Status, Profil.
class UserShell extends StatefulWidget {
  const UserShell({super.key});

  @override
  State<UserShell> createState() => _UserShellState();
}

class _UserShellState extends State<UserShell> {
  int _tab = 0;

  void _bukaStatus() => setState(() => _tab = 2);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _tab,
        children: [
          HomeTab(onOpenStatus: _bukaStatus),
          const DocumentsTab(),
          const TrackingTab(),
          const ProfileTab(),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Ek.surface,
          border: Border(top: BorderSide(color: Ek.line)),
        ),
        child: SafeArea(
          top: false,
          child: Row(
            children: [
              _TabNav(
                key: const Key('nav-eksplor'),
                icon: Icons.explore_outlined,
                iconAktif: Icons.explore,
                label: 'Eksplor',
                aktif: _tab == 0,
                onTap: () => setState(() => _tab = 0),
              ),
              _TabNav(
                key: const Key('nav-dokumen'),
                icon: Icons.description_outlined,
                iconAktif: Icons.description,
                label: 'Dokumen',
                aktif: _tab == 1,
                onTap: () => setState(() => _tab = 1),
              ),
              _TabNav(
                key: const Key('nav-status'),
                icon: Icons.route_outlined,
                iconAktif: Icons.route,
                label: 'Status',
                aktif: _tab == 2,
                onTap: () => setState(() => _tab = 2),
              ),
              _TabNav(
                key: const Key('nav-profil'),
                icon: Icons.person_outline,
                iconAktif: Icons.person,
                label: 'Profil',
                aktif: _tab == 3,
                onTap: () => setState(() => _tab = 3),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TabNav extends StatelessWidget {
  const _TabNav({
    super.key,
    required this.icon,
    required this.iconAktif,
    required this.label,
    required this.aktif,
    required this.onTap,
  });

  final IconData icon;
  final IconData iconAktif;
  final String label;
  final bool aktif;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final warna = aktif ? Ek.pink : Ek.ink2;
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(aktif ? iconAktif : icon, size: 22, color: warna),
              const SizedBox(height: 4),
              Text(
                label,
                maxLines: 2,
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: aktif ? FontWeight.w800 : FontWeight.w600,
                  color: warna,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
