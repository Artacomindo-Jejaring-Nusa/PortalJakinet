import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/invoice.dart';
import '../providers/customer_provider.dart';
import '../widgets/portal_filter.dart';
import '../widgets/portal_panel.dart';
import 'payment_screen.dart';

class PaymentGuideScreen extends StatefulWidget {
  final CustomerProvider customer;
  final ValueChanged<Invoice>? onPay;
  final VoidCallback onChat;
  const PaymentGuideScreen({
    super.key,
    required this.customer,
    required this.onPay,
    required this.onChat,
  });
  @override
  State<PaymentGuideScreen> createState() => _PaymentGuideScreenState();
}

class _PaymentGuideScreenState extends State<PaymentGuideScreen> {
  String method = 'va';
  static const guides = {
    'va': (
      'Transfer bank',
      [
        (
          'Pilih bank',
          'Di Xendit, pilih Virtual Account, lalu pilih bank yang kamu gunakan.',
        ),
        (
          'Salin nomor virtual account',
          'Buka aplikasi bank dan pilih menu pembayaran virtual account.',
        ),
        (
          'Konfirmasi pembayaran',
          'Tempel nomor, cek nominal, lalu ikuti petunjuk aplikasi bank.',
        ),
      ],
    ),
    'qr': (
      'QRIS dan dompet digital',
      [
        (
          'Pilih metode pembayaran',
          'Pilih QRIS atau dompet digital di halaman Xendit.',
        ),
        (
          'Buka aplikasi pembayaran',
          'Pindai kode QR atau lanjutkan ke dompet digital pilihanmu.',
        ),
        (
          'Periksa dan bayar',
          'Pastikan nominal sesuai, lalu konfirmasi di aplikasi pembayaran.',
        ),
      ],
    ),
    'retail': (
      'Bayar di kasir',
      [
        ('Pilih gerai', 'Pilih gerai retail yang tersedia di halaman Xendit.'),
        (
          'Tunjukkan kode pembayaran',
          'Berikan kode kepada kasir sebelum batas waktu pembayaran.',
        ),
        (
          'Simpan struk',
          'Cek nominal, bayar di kasir, lalu simpan struk sebagai bukti.',
        ),
      ],
    ),
  };

  @override
  Widget build(BuildContext context) {
    final guide = guides[method]!;
    final primary = Theme.of(context).colorScheme.primary;
    return Scaffold(
      backgroundColor: portalBackground,
      appBar: AppBar(
        backgroundColor: Colors.white,
        scrolledUnderElevation: 0,
        centerTitle: false,
        leadingWidth: 54,
        titleSpacing: 0,
        toolbarHeight: 68,
        title: Text('Cara bayar', style: portalHeading.copyWith(fontSize: 22)),
      ),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: widget.customer,
          builder: (context, _) {
            final bill = widget.customer.nextDueInvoice;
            final amount = bill == null
                ? 'Tidak ada tagihan'
                : NumberFormat.currency(
                    locale: 'id_ID',
                    symbol: 'Rp',
                    decimalDigits: 0,
                  ).format(bill.totalHarga);
            final month = bill == null
                ? ''
                : invoicePeriod(bill).replaceFirst(RegExp(r' \d{4}$'), '');
            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 19, 20, 12),
              children: [
                PortalFilter(
                  options: const {
                    'va': 'Virtual account',
                    'qr': 'QRIS',
                    'retail': 'Gerai retail',
                  },
                  value: method,
                  onChanged: (value) => setState(() => method = value),
                ),
                const SizedBox(height: 23),
                PortalPanel(
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Total tagihan',
                              style: TextStyle(
                                color: portalMuted,
                                fontSize: 14,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              amount,
                              style: portalHeading.copyWith(
                                fontSize: bill == null ? 18 : 22,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (month.isNotEmpty) ...[
                        const SizedBox(width: 6),
                        ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: MediaQuery.sizeOf(context).width * .34,
                          ),
                          child: PortalBadge(month),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 26),
                Text(guide.$1, style: portalHeading),
                const SizedBox(height: 16),
                PortalPanel(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 20,
                  ),
                  child: Column(
                    children: [
                      for (final (index, step) in guide.$2.indexed) ...[
                        if (index > 0) const SizedBox(height: 26),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            CircleAvatar(
                              radius: 16,
                              backgroundColor: portalTint(context),
                              child: Text(
                                '${index + 1}',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: primary,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    step.$1,
                                    style: const TextStyle(
                                      fontSize: 15,
                                      height: 1.4,
                                      fontWeight: FontWeight.bold,
                                      color: portalInk,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    step.$2,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      height: 1.5,
                                      color: portalMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                if (bill?.checkout != null && widget.onPay != null)
                  FilledButton(
                    style: portalButton(context),
                    onPressed: () {
                      Navigator.pop(context);
                      widget.onPay!(bill!);
                    },
                    child: const Text('Lanjut ke Xendit'),
                  )
                else if (bill != null)
                  const Text(
                    'Tautan pembayaran belum tersedia. Hubungi CS untuk bantuan.',
                    textAlign: TextAlign.center,
                  ),
                const SizedBox(height: 6),
                TextButton(
                  onPressed: () {
                    Navigator.pop(context);
                    widget.onChat();
                  },
                  child: const Text(
                    'Butuh bantuan?  Chat CS',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
