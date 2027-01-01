import '../widgets/portal_panel.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/invoice.dart';
import '../providers/customer_provider.dart';

Future<bool> openExternal(BuildContext context, Uri uri) async {
  try {
    if (await launchUrl(uri, mode: LaunchMode.externalApplication)) return true;
  } catch (_) {
    // Keep the invoice URL private and show an actionable error.
  }
  if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Tautan tidak dapat dibuka. Coba lagi atau hubungi CS.'),
      ),
    );
  }
  return false;
}

Future<void> downloadInvoice(
  BuildContext context,
  CustomerProvider provider,
  Invoice invoice,
) async {
  final customer = provider.customerData?.pelanggan;
  if (customer == null) return;
  await openExternal(
    context,
    Uri.https('portal.ajnusa.com', '/api/invoice/${invoice.id}/pdf', {
      'phone': customer.noTelp,
      'email': customer.email,
    }),
  );
}

DateTime? _periodFromInvoiceNumber(String invoiceNumber) {
  final match = RegExp(
    r'(?:^|[^A-Za-z0-9])([A-Za-z]+)[-_ ]((?:19|20)\d{2})(?=$|[^0-9])',
    caseSensitive: false,
  ).firstMatch(invoiceNumber);
  if (match == null) return null;

  const months = {
    'january': 1,
    'february': 2,
    'march': 3,
    'april': 4,
    'may': 5,
    'june': 6,
    'july': 7,
    'august': 8,
    'september': 9,
    'october': 10,
    'november': 11,
    'december': 12,
    'januari': 1,
    'februari': 2,
    'maret': 3,
    'mei': 5,
    'juni': 6,
    'juli': 7,
    'agustus': 8,
    'oktober': 10,
    'desember': 12,
  };
  final month = months[match.group(1)!.toLowerCase()];
  final year = int.tryParse(match.group(2)!);
  if (month == null || year == null) return null;
  return DateTime(year, month);
}

String invoicePeriod(Invoice invoice) {
  final date =
      _periodFromInvoiceNumber(invoice.invoiceNumber) ??
      DateTime.tryParse(invoice.tglJatuhTempo) ??
      DateTime.tryParse(invoice.tglInvoice ?? '');
  if (date == null) return invoice.invoiceNumber;
  const months = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];
  return '${months[date.month - 1]} ${date.year}';
}

Future<void> showReceipt(
  BuildContext context,
  CustomerProvider provider,
  Invoice invoice,
  ValueChanged<int> onTab, {
  bool success = false,
}) async {
  final customer = provider.customerData?.pelanggan;
  if (customer == null || !invoice.isPaid) return;
  bool welcome = success;
  final tab = await Navigator.of(context).push<int>(
    MaterialPageRoute(
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, update) {
            final details = {
              'Pelanggan': customer.nama,
              'Layanan': customer.layanan.isEmpty
                  ? '${provider.speed} Mbps'
                  : customer.layanan,
              'Invoice': invoice.invoiceNumber,
              'Status': 'Lunas',
              if (invoice.paidAt?.isNotEmpty == true)
                'Dibayar': invoice.paidAt!.split(RegExp('[T ]')).first,
            };
            return Scaffold(
              backgroundColor: const Color(0xfff5f7fb),
              appBar: AppBar(
                toolbarHeight: 68,
                centerTitle: false,
                scrolledUnderElevation: 0,
                backgroundColor: Colors.white,
                title: Text(
                  welcome ? 'Pembayaran berhasil' : 'Bukti pembayaran',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              body: SafeArea(
                child: ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    Card(
                      margin: EdgeInsets.zero,
                      elevation: 0,
                      color: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                        side: const BorderSide(color: portalLine),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          children: [
                            const CircleAvatar(
                              radius: 34,
                              backgroundColor: Color(0xffd9f9eb),
                              child: Icon(
                                Icons.check,
                                color: Color(0xff087559),
                                size: 32,
                              ),
                            ),
                            const SizedBox(height: 18),
                            Text(
                              NumberFormat.currency(
                                locale: 'id_ID',
                                symbol: 'Rp',
                                decimalDigits: 0,
                              ).format(invoice.totalHarga),
                              style: const TextStyle(
                                fontSize: 30,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(invoicePeriod(invoice)),
                            const SizedBox(height: 18),
                            for (final item in details.entries)
                              if (item.value.isNotEmpty) ...[
                                const Divider(height: 36),
                                Row(
                                  children: [
                                    Expanded(child: Text(item.key)),
                                    Expanded(
                                      flex: 2,
                                      child: Text(
                                        item.value,
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: item.key == 'Status'
                                              ? const Color(0xff087559)
                                              : null,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                          ],
                        ),
                      ),
                    ),
                    if (!welcome)
                      TextButton.icon(
                        onPressed: () =>
                            downloadInvoice(context, provider, invoice),
                        icon: const Icon(Icons.download_outlined),
                        label: const Text('Unduh PDF'),
                      ),
                  ],
                ),
              ),
              bottomNavigationBar: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      FilledButton(
                        style: portalButton(context),
                        onPressed: () => welcome
                            ? update(() => welcome = false)
                            : Navigator.pop(context, 0),
                        child: Text(
                          welcome
                              ? 'Lihat bukti pembayaran'
                              : 'Kembali ke beranda',
                        ),
                      ),
                      TextButton(
                        onPressed: () =>
                            Navigator.pop(context, welcome ? 0 : 1),
                        child: Text(
                          welcome ? 'Kembali ke beranda' : 'Riwayat transaksi',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    ),
  );
  if (tab != null && context.mounted) onTab(tab);
}
