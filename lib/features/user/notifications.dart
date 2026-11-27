import 'package:flutter/material.dart';

import '../../core/models.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: PageAppBar(
        'Notifikasi',
        actions: [
          if (store.unreadCount > 0)
            TextButton(
              onPressed: store.markAllRead,
              child: const Text(
                'Tandai dibaca',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
        ],
      ),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final daftar = store.notifications;
          if (daftar.isEmpty) {
            return const EmptyNote(
              'Belum ada notifikasi. Perkembangan pengajuanmu muncul di sini.',
              padding: EdgeInsets.fromLTRB(32, 64, 32, 32),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            itemCount: daftar.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, i) => _Notifikasi(daftar[i]),
          );
        },
      ),
    );
  }
}

class _Notifikasi extends StatelessWidget {
  const _Notifikasi(this.notif);

  final NotifItem notif;

  @override
  Widget build(BuildContext context) {
    return CardX(
      padding: const EdgeInsets.all(14),
      child: InkWell(
        onTap: notif.dibaca ? null : () => store.markNotifRead(notif.id),
        borderRadius: BorderRadius.circular(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Icon(
                notif.dibaca
                    ? Icons.radio_button_unchecked
                    : Icons.brightness_1,
                size: 10,
                color: notif.dibaca ? Ek.line : Ek.pink,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    notif.judul,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    notif.isi,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: Ek.ink2,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    notif.waktu,
                    style: const TextStyle(
                      fontSize: 10,
                      color: Ek.ink2,
                      letterSpacing: 0.3,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
