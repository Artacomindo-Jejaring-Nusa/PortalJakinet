import '../widgets/portal_panel.dart';
import '../widgets/portal_filter.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'payment_screen.dart';
import '../providers/customer_provider.dart';
import '../models/invoice.dart';

class HistoryTab extends StatefulWidget {
  final ValueChanged<Invoice>? onPay;
  final ValueChanged<int>? onTab;
  final VoidCallback? onGuide;
  const HistoryTab({super.key, this.onPay, this.onTab, this.onGuide});

  @override
  State<HistoryTab> createState() => _HistoryTabState();
}

class _HistoryTabState extends State<HistoryTab> {
  String _filter = 'all'; // 'all', 'unpaid', 'paid'

  String _formatCurrency(int amount) {
    return NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp',
      decimalDigits: 0,
    ).format(amount);
  }

  String _formatDate(String dateStr) {
    if (dateStr.isEmpty) return '-';
    try {
      final date = DateTime.parse(dateStr);
      return DateFormat('d MMMM yyyy', 'id_ID').format(date);
    } catch (e) {
      return dateStr;
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CustomerProvider>();
    final invoices = provider.activeInvoices;
    final primaryColor = Theme.of(context).colorScheme.primary;

    int getInvoiceRank(Invoice inv) {
      return inv.isPaid
          ? 2
          : inv.isExpired()
          ? 3
          : 1;
    }

    final filtered =
        invoices.where((invoice) {
          if (_filter == 'unpaid') return !invoice.isPaid;
          if (_filter == 'paid') return invoice.isPaid;
          return true;
        }).toList()..sort((a, b) {
          final rankA = getInvoiceRank(a);
          final rankB = getInvoiceRank(b);
          if (rankA != rankB) return rankA.compareTo(rankB);

          if (a.tglJatuhTempo.isEmpty) return 1;
          if (b.tglJatuhTempo.isEmpty) return -1;
          return b.tglJatuhTempo.compareTo(a.tglJatuhTempo);
        });

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 19, 20, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PortalFilter(
            options: const {
              'all': 'Semua',
              'unpaid': 'Belum lunas',
              'paid': 'Lunas',
            },
            value: _filter,
            onChanged: (value) => setState(() => _filter = value),
          ),
          const SizedBox(height: 20),
          // Invoice list
          Expanded(
            child: filtered.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.receipt_long,
                          size: 64,
                          color: Colors.grey.shade400,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Tidak ada invoice ditemukan',
                          style: TextStyle(
                            color: Colors.grey.shade600,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    itemCount: filtered.length,
                    itemBuilder: (context, index) {
                      final invoice = filtered[index];
                      final paid = invoice.isPaid;
                      final expired =
                          invoice.isExpired() ||
                          (!paid &&
                              invoice.id != provider.currentActiveBill?.id);
                      final date = paid
                          ? invoice.paidAt
                          : invoice.tglJatuhTempo;
                      final payable =
                          !paid && !expired && invoice.checkout != null;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: PortalPanel(
                          padding: const EdgeInsets.fromLTRB(16, 14, 12, 8),
                          onTap: paid
                              ? () => showReceipt(
                                  context,
                                  provider,
                                  invoice,
                                  widget.onTab ?? (_) {},
                                )
                              : null,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      invoicePeriod(invoice),
                                      style: portalHeading.copyWith(
                                        fontSize: 16,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  ConstrainedBox(
                                    constraints: BoxConstraints(
                                      maxWidth:
                                          MediaQuery.sizeOf(context).width *
                                          .34,
                                    ),
                                    child: PortalBadge(
                                      paid
                                          ? 'Lunas'
                                          : expired
                                          ? 'Kedaluwarsa'
                                          : 'Belum lunas',
                                      background: paid
                                          ? const Color(0xffd9f9eb)
                                          : const Color(0xfffff1d5),
                                      foreground: paid
                                          ? const Color(0xff087559)
                                          : const Color(0xff924500),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 3),
                              Text(
                                _formatCurrency(invoice.totalHarga),
                                style: portalHeading,
                              ),
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      date != null && date.isNotEmpty
                                          ? '${paid ? "Dibayar" : "Jatuh tempo"} ${_formatDate(date)}'
                                          : invoice.invoiceNumber,
                                      style: const TextStyle(
                                        color: portalMuted,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ),
                                  TextButton.icon(
                                    onPressed: () => downloadInvoice(
                                      context,
                                      provider,
                                      invoice,
                                    ),
                                    icon: const Icon(
                                      Icons.file_download_outlined,
                                      size: 22,
                                    ),
                                    label: const Text(
                                      'PDF',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              if (!paid && !expired)
                                SizedBox(
                                  width: double.infinity,
                                  child: FilledButton(
                                    style: FilledButton.styleFrom(
                                      backgroundColor: primaryColor,
                                    ),
                                    onPressed: () {
                                      if (payable) {
                                        widget.onPay?.call(invoice);
                                      } else {
                                        openExternal(
                                          context,
                                          Uri.parse(provider.brandWhatsapp),
                                        );
                                      }
                                    },
                                    child: Text(
                                      payable ? 'Bayar' : 'Hubungi CS',
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
          if (widget.onGuide != null)
            Center(
              child: TextButton(
                onPressed: widget.onGuide,
                child: const Text('Cara pembayaran'),
              ),
            ),
        ],
      ),
    );
  }
}
