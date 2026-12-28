import 'package:flutter/material.dart';
import '../../widgets/portal_panel.dart';

class InstallationTab extends StatelessWidget {
  const InstallationTab({super.key});
  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(20),
    children: [
      PortalPanel(
        padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 22),
        child: Column(
          children: [
            const CircleAvatar(
              radius: 34,
              backgroundColor: Color(0xffe5efff),
              child: Icon(
                Icons.router_outlined,
                size: 32,
                color: Color(0xff2457a2),
              ),
            ),
            const SizedBox(height: 22),
            const Text('Instalasi', style: portalHeading),
            const SizedBox(height: 12),
            PortalBadge(
              'Segera hadir',
              background: const Color(0xffffebeb),
              foreground: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: 20),
            const Text(
              'Jadwal dan laporan instalasi akan tersedia setelah surat perintah kerja (SPK) diterbitkan melalui sistem.',
              textAlign: TextAlign.center,
              style: TextStyle(color: portalMuted, height: 1.5),
            ),
          ],
        ),
      ),
    ],
  );
}
