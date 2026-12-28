import '../widgets/portal_panel.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../providers/customer_provider.dart';

class SettingsTab extends StatelessWidget {
  final VoidCallback onGuide;
  const SettingsTab({super.key, required this.onGuide});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CustomerProvider>();
    final customer = provider.customerData?.pelanggan;
    final primaryColor = Theme.of(context).colorScheme.primary;

    if (customer == null) {
      return const Center(child: Text('Data pelanggan tidak ditemukan'));
    }

    final phone = customer.noTelp.replaceAll(RegExp(r'[^0-9+]'), '');
    final masked = phone.isEmpty
        ? '-'
        : phone.length <= 8
        ? '\u2022\u2022\u2022\u2022'
        : '${phone.substring(0, 4)}  \u2022\u2022\u2022\u2022  ${phone.substring(phone.length - 4)}';
    final name = customer.nama.trim();
    final initials = name
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .take(2)
        .map((w) => w.characters.first)
        .join()
        .toUpperCase();
    final address = customer.alamat2.isNotEmpty
        ? customer.alamat2
        : customer.alamat;
    final brand = provider.isJelantik ? 'Jelantik' : 'Jakinet';
    final package = customer.layanan.isEmpty
        ? brand
        : RegExp(r'\d+\s*Mbps', caseSensitive: false).hasMatch(customer.layanan)
        ? '$brand  \u2022  ${provider.speed} Mbps'
        : customer.layanan;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 4),
      children: [
        PortalPanel(
          padding: const EdgeInsets.fromLTRB(18, 23, 10, 23),
          child: Row(
            children: [
              CircleAvatar(
                radius: 29,
                backgroundColor: portalTint(context),
                child: Text(
                  initials,
                  style: portalHeading.copyWith(color: primaryColor),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: portalHeading),
                    const SizedBox(height: 5),
                    Text(
                      'ID  ${provider.customerId}',
                      style: const TextStyle(fontSize: 14, color: portalMuted),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Salin ID',
                icon: Icon(Icons.copy_outlined, color: primaryColor, size: 21),
                onPressed: () async {
                  await Clipboard.setData(
                    ClipboardData(text: provider.customerId),
                  );
                  if (context.mounted) {
                    ScaffoldMessenger.of(
                      context,
                    ).showSnackBar(const SnackBar(content: Text('ID disalin')));
                  }
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 28),
        Text(
          'Informasi pelanggan',
          style: portalHeading.copyWith(fontSize: 18),
        ),
        const SizedBox(height: 18),
        PortalPanel(
          padding: const EdgeInsets.symmetric(horizontal: 19),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _field('WhatsApp', masked),
              const Divider(height: 1, color: portalLine),
              _field('Lokasi pemasangan', address.isEmpty ? '-' : address),
              const Divider(height: 1, color: portalLine),
              _field('Paket internet', package),
              const Divider(height: 1, color: portalLine),
              _field(
                'Status layanan',
                provider.subscriptionStatus,
                color: provider.isActive
                    ? const Color(0xff087559)
                    : const Color(0xffb42318),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        OutlinedButton(
          onPressed: onGuide,
          style: OutlinedButton.styleFrom(
            backgroundColor: Colors.white,
            foregroundColor: primaryColor,
            side: BorderSide(color: primaryColor),
            minimumSize: const Size.fromHeight(50),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(15),
            ),
          ),
          child: const Text(
            'Panduan aplikasi',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
          ),
        ),
        const SizedBox(height: 4),
        TextButton(
          onPressed: () {
            showDialog(
              context: context,
              builder: (context) => AlertDialog(
                title: const Text('Keluar'),
                content: const Text(
                  'Apakah Anda yakin ingin keluar dari portal?',
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Batal'),
                  ),
                  TextButton(
                    onPressed: () async {
                      Navigator.pop(context);
                      await provider.logout();
                    },
                    child: const Text(
                      'Keluar',
                      style: TextStyle(color: Colors.red),
                    ),
                  ),
                ],
              ),
            );
          },
          child: const Text(
            'Keluar dari akun',
            style: TextStyle(color: portalInk, fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
  }

  Widget _field(String title, String value, {Color color = portalInk}) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                color: portalMuted,
                fontSize: 13,
                height: 1.25,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              value,
              style: TextStyle(
                fontSize: 16,
                height: 1.25,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ],
        ),
      );
}
