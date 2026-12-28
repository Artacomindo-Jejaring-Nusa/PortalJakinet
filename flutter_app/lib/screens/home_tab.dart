import '../widgets/app_update_notice.dart';
import '../widgets/portal_panel.dart';
import '../models/invoice.dart';
import 'payment_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'payment_guide_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../providers/customer_provider.dart';
import '../widgets/app_tutorial_overlay.dart';

class HomeTab extends StatefulWidget {
  final ValueChanged<int> onTab;
  final ValueChanged<Invoice>? onPay;
  final VoidCallback? onReport;
  const HomeTab({super.key, required this.onTab, this.onPay, this.onReport});

  @override
  State<HomeTab> createState() => HomeTabState();
}

class HomeTabState extends State<HomeTab> {
  // GlobalKeys for Tutorial Bar
  final GlobalKey _keyProfileCard = GlobalKey();
  final GlobalKey _keyBillingCard = GlobalKey();
  final GlobalKey _keySpeedCard = GlobalKey();
  final GlobalKey _keyQuickActions = GlobalKey();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkFirstTimeTutorial();
    });
  }

  Future<void> _checkFirstTimeTutorial() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final hasSeen = prefs.getBool('has_seen_home_tutorial_v1') ?? false;
      if (!hasSeen && mounted) {
        // Beri sedikit delay agar widget selesai render sempurna
        await Future.delayed(const Duration(milliseconds: 500));
        if (mounted) {
          showTutorial();
        }
      }
    } catch (e) {
      debugPrint('Error checking tutorial: $e');
    }
  }

  void showTutorial() {
    final provider = context.read<CustomerProvider>();
    final bill = provider.nextDueInvoice;
    AppTutorialOverlay.show(
      context: context,
      steps: [
        TutorialStep(
          targetKey: _keyProfileCard,
          title: 'Salin ID pelanggan',
          description:
              'Ketuk ikon salin di samping ID untuk membagikannya ke tim bantuan.',
          icon: Icons.copy_outlined,
        ),
        TutorialStep(
          targetKey: _keySpeedCard,
          title: 'Periksa koneksi',
          summary: 'Internet rumah',
          value: '${provider.speed} Mbps  -  Fiber Unlimited',
          description:
              'Di beranda, lihat kecepatan paket dan status layanan internet Anda.',
          icon: Icons.wifi,
        ),
        TutorialStep(
          targetKey: _keyBillingCard,
          title: 'Pantau pembayaran',
          summary: 'Tagihan bulan ini',
          value: bill == null
              ? 'Tidak ada tagihan'
              : _formatCurrency(bill.totalHarga),
          description:
              'Ketuk Bayar sekarang untuk membuka Xendit. Setelah lunas, bukti pembayaran tersedia di Riwayat.',
          icon: Icons.receipt_long_outlined,
        ),
        TutorialStep(
          targetKey: _keyQuickActions,
          title: 'Minta bantuan',
          summary: 'Pusat bantuan',
          value: 'Tiket gangguan  -  Chat CS',
          description:
              'Pilih Lapor kendala di beranda. Pantau penanganannya di menu Tiket.',
          icon: Icons.headset_mic_outlined,
        ),
      ],
      onFinish: () async {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool('has_seen_home_tutorial_v1', true);
      },
    );
  }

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

  void _copyToClipboard(BuildContext context, String text) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle, color: Colors.white, size: 18),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'ID Pelanggan $text berhasil disalin',
                style: const TextStyle(fontWeight: FontWeight.w500),
              ),
            ),
          ],
        ),
        backgroundColor: const Color(0xFF0F172A),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CustomerProvider>();
    final customer = provider.customerData?.pelanggan;
    final invoices = provider.activeInvoices;
    final nextInvoice = provider.nextDueInvoice;
    final primaryColor = Theme.of(context).colorScheme.primary;

    if (customer == null) {
      return const Center(child: Text('Data pelanggan tidak ditemukan'));
    }

    final canPay = nextInvoice?.checkout != null;
    final receipts = invoices.where((i) => i.isPaid).toList()
      ..sort(
        (a, b) => (b.paidAt ?? b.tglJatuhTempo).compareTo(
          a.paidAt ?? a.tglJatuhTempo,
        ),
      );
    final receipt = nextInvoice == null ? receipts.firstOrNull : null;
    final tint = primaryColor.withValues(alpha: .09);
    const heading = TextStyle(
      fontSize: 18,
      fontWeight: FontWeight.bold,
      color: Color(0xff142445),
    );
    final card = BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: const Color(0xffe3e9f2)),
    );
    Widget action(IconData icon, String title, VoidCallback tap) => Expanded(
      child: TextButton(
        onPressed: tap,
        style: TextButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 8),
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: tint,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(icon, color: primaryColor, size: 23),
            ),
            const SizedBox(height: 8),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: Color(0xff142445),
              ),
            ),
          ],
        ),
      ),
    );
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
      children: [
        Column(
          key: _keyProfileCard,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Halo, ${customer.nama}',
              style: heading.copyWith(fontSize: 23),
            ),
            InkWell(
              onTap: () => _copyToClipboard(context, provider.customerId),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Row(
                  children: [
                    Flexible(
                      child: Text(
                        'ID Pelanggan   ${provider.customerId}',
                        style: const TextStyle(color: Color(0xff526686)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Icon(Icons.copy_rounded, color: primaryColor, size: 20),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        const AppUpdateNotice(),
        Container(
          key: _keySpeedCard,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: primaryColor,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Row(
            children: [
              Expanded(
                flex: 3,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Fiber Unlimited',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    Text.rich(
                      TextSpan(
                        text: provider.speed,
                        style: const TextStyle(
                          fontSize: 42,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                        children: const [
                          TextSpan(
                            text: ' Mbps',
                            style: TextStyle(fontSize: 17),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(22),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 7,
                      ),
                      child: Text(
                        '\u25CF  ${provider.subscriptionStatus}',
                        style: TextStyle(
                          color: provider.isActive
                              ? const Color(0xff007856)
                              : Colors.red.shade800,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                flex: 2,
                child: AspectRatio(
                  aspectRatio: 1,
                  child: CustomPaint(painter: _RouterPainter(primaryColor)),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Container(
          key: _keyBillingCard,
          decoration: card,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    nextInvoice == null
                        ? 'Tagihan'
                        : 'Tagihan ${invoicePeriod(nextInvoice).replaceFirst(RegExp(r' \d{4}$'), '')}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  if (nextInvoice == null &&
                      invoices.isNotEmpty &&
                      invoices.every((i) => i.isPaid))
                    const PortalBadge(
                      'Lunas',
                      foreground: Color(0xff087559),
                      background: Color(0xffd9f9eb),
                    ),
                  if (nextInvoice != null)
                    PortalBadge(
                      nextInvoice.statusInvoice,
                      foreground: const Color(0xff924500),
                      background: const Color(0xfffff1d5),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                nextInvoice == null
                    ? 'Tidak ada tagihan'
                    : _formatCurrency(nextInvoice.totalHarga),
                style: heading.copyWith(fontSize: 23),
              ),
              if (nextInvoice != null)
                Text(
                  'Jatuh tempo ${_formatDate(nextInvoice.tglJatuhTempo)}',
                  style: const TextStyle(color: Color(0xff526686)),
                ),
              const SizedBox(height: 10),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: canPay ? primaryColor : tint,
                  foregroundColor: canPay ? Colors.white : primaryColor,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: canPay
                    ? () => widget.onPay?.call(nextInvoice!)
                    : receipt != null
                    ? () =>
                          showReceipt(context, provider, receipt, widget.onTab)
                    : () => widget.onTab(1),
                child: Text(
                  canPay
                      ? 'Bayar sekarang'
                      : receipt != null
                      ? 'Lihat bukti pembayaran'
                      : 'Lihat riwayat pembayaran',
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        const Text('Akses cepat', style: heading),
        Row(
          key: _keyQuickActions,
          children: [
            action(Icons.menu_book_outlined, 'Cara bayar', paymentGuide),
            action(
              Icons.confirmation_number_outlined,
              'Lapor kendala',
              widget.onReport ?? () => widget.onTab(2),
            ),
            action(Icons.chat_outlined, 'Chat CS', () => widget.onTab(3)),
          ],
        ),
        const SizedBox(height: 10),
        Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          child: ListTile(
            leading: Icon(Icons.receipt_long_outlined, color: primaryColor),
            title: const Text(
              'Riwayat transaksi',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            trailing: Icon(Icons.chevron_right, color: primaryColor),
            onTap: () => widget.onTab(1),
          ),
        ),
      ],
    );
  }

  void paymentGuide() {
    final customer = context.read<CustomerProvider>();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PaymentGuideScreen(
          customer: customer,
          onPay: widget.onPay,
          onChat: () => widget.onTab(3),
        ),
      ),
    );
  }
}

class _RouterPainter extends CustomPainter {
  final Color accent;
  const _RouterPainter(this.accent);
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 120, size.height / 120);
    final paint = Paint()
      ..color = Colors.white
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 5
      ..style = PaintingStyle.stroke;
    for (final radius in [16.0, 32.0, 48.0]) {
      canvas.drawArc(
        Rect.fromCircle(center: const Offset(60, 53), radius: radius),
        -2.28,
        1.42,
        false,
        paint,
      );
    }
    paint.style = PaintingStyle.fill;
    canvas.drawCircle(const Offset(60, 53), 4, paint);
    paint.color = const Color(0xffbfd4fa);
    for (final x in [12.0, 108.0]) {
      canvas.drawLine(Offset(x, 48), Offset(x, 90), paint);
    }
    canvas.drawPath(
      Path()
        ..moveTo(5, 85)
        ..lineTo(115, 85)
        ..lineTo(115, 98)
        ..lineTo(57, 115)
        ..lineTo(5, 98)
        ..close(),
      paint,
    );
    paint.color = Colors.white;
    canvas.drawPath(
      Path()
        ..moveTo(5, 85)
        ..lineTo(57, 70)
        ..lineTo(115, 85)
        ..lineTo(57, 102)
        ..close(),
      paint,
    );
    paint.color = accent;
    for (int i = 0; i < 3; i++) {
      canvas.drawCircle(Offset(14 + i * 7, 95 + i * 2.2), 2, paint);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_RouterPainter oldDelegate) =>
      accent != oldDelegate.accent;
}
