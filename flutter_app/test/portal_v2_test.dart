import 'package:flutter_app/screens/pesan_tab.dart';
import 'package:flutter_app/screens/ticket_detail_screen.dart';
import 'package:flutter_app/models/chat_message.dart';
import 'package:flutter_app/models/technician_ticket.dart';
import 'package:flutter_app/screens/payment_screen.dart';
import 'package:flutter_app/screens/report_screen.dart';
import 'package:flutter_app/providers/chat_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_app/models/customer_data.dart';
import 'package:flutter_app/models/invoice.dart';
import 'package:flutter_app/providers/customer_provider.dart';
import 'package:flutter_app/screens/dashboard_screen.dart';
import 'package:flutter_app/screens/home_tab.dart';
import 'package:flutter_app/screens/settings_tab.dart';
import 'package:flutter_app/screens/history_tab.dart';
import 'package:flutter_app/screens/ticket_tab.dart';

class _Customer extends ChangeNotifier implements CustomerProvider {
  _Customer(this.link);
  final String? link;
  @override
  bool get isJelantik => true;
  @override
  CustomerData get customerData => CustomerData.fromJson({
    'pelanggan': {
      'nama': 'Pelanggan Dengan Nama Sangat Panjang',
      'no_telp': '089812347819',
      'layanan': 'Internet 100 Mbps',
      'alamat_2': 'Luar Pinus Elok',
    },
  });
  @override
  String get customerId => '1234567890';
  @override
  String get speed => '100';
  @override
  String get subscriptionStatus => 'Aktif';
  @override
  bool get isActive => true;
  @override
  String get brandWhatsapp => 'https://example.com';
  @override
  Invoice? get nextDueInvoice => link == null
      ? null
      : Invoice.fromJson({
          'status_invoice': 'Pending',
          'tgl_invoice': '2026-12-01',
          'total_harga': 248640,
          'payment_link': link,
        });
  @override
  Invoice? get currentActiveBill => nextDueInvoice;
  @override
  List<Invoice> get activeInvoices => [?nextDueInvoice];
  @override
  List<TechnicianTicket> get tickets => const [];
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Chat extends ChangeNotifier implements ChatProvider {
  @override
  bool isConnected = true;
  final sentTexts = <String>[];
  @override
  void sendMessage(
    String text, {
    String type = 'text',
    String? attachmentUrl,
  }) => sentTexts.add(text);
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _LiveCustomer extends _Customer {
  _LiveCustomer(this.isJelantik) : super(null);
  @override
  final bool isJelantik;
  @override
  List<TechnicianTicket> get activeTickets => [
    TechnicianTicket.fromJson({'id': 268, 'ticket_number': 'TF-0268'}),
  ];
}

class _LiveChat extends _Chat {
  @override
  final messages = [
    ChatMessage(
      roomId: 1,
      senderType: 'admin',
      senderName: 'Humairoh',
      message: 'Halo',
      createdAt: DateTime.now(),
    ),
    ChatMessage(
      roomId: 1,
      senderType: 'customer',
      senderName: 'Adi',
      message: 'Internet terputus',
      createdAt: DateTime.now(),
      status: 'read',
    ),
  ];
  @override
  bool get isOtherTyping => false;
  @override
  bool get isLoadingHistory => false;
  @override
  set onMessageAppended(void Function({bool isHistoryLoaded})? callback) {}
  @override
  Future<void> initChat({
    required int pelangganId,
    required String brand,
    required String name,
  }) async {}
  @override
  void notifyTyping(bool isTyping) {}
  @override
  bool handleQuickInput(String text) => text == '1';
}

class _TicketCustomer extends _Customer {
  _TicketCustomer() : super(null);
  @override
  List<TechnicianTicket> get tickets => [
    TechnicianTicket.fromJson({
      'id': 1,
      'ticket_number': 'TF-1',
      'judul': 'Internet terputus',
      'status': 'Closed',
      'solution': 'Koneksi normal',
    }),
    TechnicianTicket.fromJson({
      'id': 2,
      'ticket_number': 'TF-2',
      'judul': 'Koneksi lambat',
      'status': 'Open',
    }),
  ];
}

void main() {
  testWidgets('Ticket filters and compact detail navigation', (tester) async {
    final customer = _TicketCustomer();
    bool chat = false;
    await tester.pumpWidget(
      ChangeNotifierProvider<CustomerProvider>.value(
        value: customer,
        child: MaterialApp(
          home: Scaffold(body: TicketTab(onGoToChat: () => chat = true)),
        ),
      ),
    );
    await tester.tap(find.text('Aktif'));
    await tester.pumpAndSettle();
    expect(find.text('Internet terputus'), findsNothing);
    await tester.tap(find.text('Selesai'));
    await tester.pumpAndSettle();
    expect(find.text('Koneksi lambat'), findsNothing);
    await tester.tap(find.text('Internet terputus'));
    await tester.pumpAndSettle();
    expect(find.text('Riwayat penanganan'), findsOneWidget);
    expect(find.text('Koneksi normal'), findsOneWidget);
    await tester.tap(find.text('Hubungi CS tentang tiket ini'));
    await tester.pumpAndSettle();
    expect(chat, isTrue);
  });

  for (final jelantik in [true, false]) {
    testWidgets('Live chat, ticket and composer jelantik=$jelantik', (
      tester,
    ) async {
      tester.view.physicalSize = Size(jelantik ? 390 : 320, 740);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final chat = _LiveChat();
      final color = jelantik
          ? const Color(0xff124adb)
          : const Color(0xffc52132);
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<CustomerProvider>.value(
              value: _LiveCustomer(jelantik),
            ),
            ChangeNotifierProvider<ChatProvider>.value(value: chat),
          ],
          child: MaterialApp(
            theme: ThemeData(
              colorScheme: ColorScheme.fromSeed(
                seedColor: color,
                primary: color,
              ),
            ),
            home: const PesanTab(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Customer Support'), findsOneWidget);
      expect(find.textContaining('Humairoh'), findsOneWidget);
      expect(find.text('Hari ini'), findsOneWidget);
      expect(find.byTooltip('Kirim Foto'), findsOneWidget);
      await tester.tap(find.text('Lihat tiket TF-0268'));
      await tester.pumpAndSettle();
      expect(find.byType(TicketDetailScreen), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Bantuan umum'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Tutup bantuan'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Tes pesan');
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Kirim pesan'));
      await tester.pumpAndSettle();
      expect(chat.sentTexts, ['Tes pesan']);
    });
  }

  Invoice bill(String status) => Invoice.fromJson({
    'status_invoice': status,
    'payment_link': 'https://checkout.xendit.co/example',
    'invoice_number': 'INV-1',
    'total_harga': 248640,
  });
  test('Paid and unpaid invoice states remain distinct', () {
    for (final status in ['Belum Lunas', 'Unpaid', 'Pending']) {
      expect(bill(status).isPaid, isFalse);
      expect(bill(status).checkout?.host, 'checkout.xendit.co');
    }
    for (final status in ['Lunas', 'Paid', 'Expired', 'Batal']) {
      expect(bill(status).checkout, isNull);
    }
  });
  test('Invoice period follows cycle encoded in invoice number', () {
    final january = Invoice.fromJson({
      'invoice_number': 'JELANTIK/ftth/FATIMAH/JANUARY-2027/WARINGIN/mah',
      'tgl_invoice': '2026-12-27',
      'tgl_jatuh_tempo': '2027-01-01',
      'total_harga': 166500,
    });
    expect(invoicePeriod(january), 'Januari 2027');

    final december = Invoice.fromJson({
      'invoice_number': 'JELANTIK/ftth/FATIMAH/DECEMBER-2026/WARINGIN/mah',
      'tgl_invoice': '2026-12-10',
      'tgl_jatuh_tempo': '2026-12-10',
      'total_harga': 166500,
    });
    expect(invoicePeriod(december), 'Desember 2026');

    final legacy = Invoice.fromJson({
      'invoice_number': 'INV-LEGACY',
      'tgl_invoice': '2026-12-27',
      'tgl_jatuh_tempo': '2027-01-01',
      'total_harga': 166500,
    });
    expect(invoicePeriod(legacy), 'Januari 2027');
  });
  testWidgets('Receipt only opens after a paid status', (tester) async {
    final tabs = <int>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => Column(
              children: [
                for (final status in ['Belum Lunas', 'Lunas'])
                  TextButton(
                    onPressed: () => showReceipt(
                      context,
                      _Customer(null),
                      bill(status),
                      tabs.add,
                      success: true,
                    ),
                    child: Text(status),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Belum Lunas'));
    await tester.pumpAndSettle();
    expect(find.text('Pembayaran berhasil'), findsNothing);
    await tester.tap(find.text('Lunas'));
    await tester.pumpAndSettle();
    expect(find.text('Pembayaran berhasil'), findsOneWidget);
    await tester.tap(find.text('Lihat bukti pembayaran'));
    await tester.pumpAndSettle();
    expect(find.text('Bukti pembayaran'), findsOneWidget);
    await tester.drag(find.byType(ListView), const Offset(0, -350));
    await tester.pumpAndSettle();
    expect(find.text('Unduh PDF'), findsOneWidget);
    await tester.tap(find.text('Riwayat transaksi'));
    await tester.pumpAndSettle();
    expect(tabs, [1]);
  });
  testWidgets('Report requires complaint and connected chat', (tester) async {
    final chat = _Chat()..isConnected = false;
    await tester.pumpWidget(
      ChangeNotifierProvider<ChatProvider>.value(
        value: chat,
        child: const MaterialApp(home: ReportScreen(address: 'Jalan A')),
      ),
    );
    await tester.tap(find.text('Kirim laporan ke CS'));
    await tester.pump();
    expect(find.text('Isi keluhan terlebih dahulu'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField), 'Modem mati');
    await tester.tap(find.text('Kirim laporan ke CS'));
    await tester.pump();
    expect(chat.sentTexts, isEmpty);
    chat.isConnected = true;
    await tester.tap(find.text('Kirim laporan ke CS'));
    await tester.pumpAndSettle();
    expect(chat.sentTexts.single, contains('Modem mati'));
  });

  testWidgets('Tutorial covers service, billing and support', (tester) async {
    SharedPreferences.setMockInitialValues({'has_seen_home_tutorial_v1': true});
    final key = GlobalKey<HomeTabState>();
    await tester.pumpWidget(
      ChangeNotifierProvider<CustomerProvider>.value(
        value: _Customer(null),
        child: MaterialApp(
          home: Scaffold(
            body: HomeTab(key: key, onTab: (_) {}),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    key.currentState!.showTutorial();
    await tester.pumpAndSettle();
    for (final title in [
      'Periksa koneksi',
      'Pantau pembayaran',
      'Minta bantuan',
    ]) {
      await tester.tap(find.text('Lanjut'));
      await tester.pumpAndSettle();
      expect(find.text(title), findsOneWidget);
    }
    await tester.tap(find.text('Kembali ke beranda'));
    await tester.pumpAndSettle();
    expect(find.text('Minta bantuan'), findsNothing);
  });
  testWidgets('Navigation maps visual order to existing tab indices', (
    tester,
  ) async {
    final taps = <int>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          bottomNavigationBar: PortalNavigation(
            index: 0,
            onTab: taps.add,
            hasTickets: true,
          ),
        ),
      ),
    );
    for (final label in ['Riwayat', 'Tiket', 'Beranda', 'Pesan', 'Akun']) {
      await tester.tap(find.text(label));
    }
    expect(taps, [1, 2, 0, 3, 4]);
  });
  for (final link in [null, '#', 'https://example.com']) {
    testWidgets('Home billing and shortcuts at 320px link=$link', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 820);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues({
        'has_seen_home_tutorial_v1': true,
      });
      final taps = <int>[];
      final customer = _Customer(link);
      Future<void> show(Widget child) async {
        await tester.pumpWidget(
          ChangeNotifierProvider<CustomerProvider>.value(
            value: customer,
            child: MaterialApp(home: Scaffold(body: child)),
          ),
        );
        await tester.pumpAndSettle();
      }

      final payments = <Invoice>[];
      await show(HomeTab(onTab: taps.add, onPay: payments.add));
      if (link?.startsWith('https') == true) {
        await tester.ensureVisible(find.text('Bayar sekarang'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Bayar sekarang'));
        expect(payments.single.checkout.toString(), link);
      }
      expect(
        find.text('Bayar sekarang'),
        link?.startsWith('https') == true ? findsOneWidget : findsNothing,
      );
      for (final label in ['Lapor kendala', 'Chat CS', 'Riwayat transaksi']) {
        await Scrollable.ensureVisible(
          tester.element(find.text(label)),
          alignment: .5,
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text(label));
      }
      expect(taps, [2, 3, 1]);
      await Scrollable.ensureVisible(
        tester.element(find.text('Cara bayar')),
        alignment: .5,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cara bayar'));
      await tester.pumpAndSettle();
      expect(find.text('Virtual account'), findsOneWidget);
      expect(find.text('Transfer bank'), findsOneWidget);
      await tester.tap(find.text('QRIS'));
      await tester.pumpAndSettle();
      expect(find.text('QRIS dan dompet digital'), findsOneWidget);
      await tester.tap(find.text('Gerai retail'));
      await tester.pumpAndSettle();
      expect(find.text('Bayar di kasir'), findsOneWidget);
      final valid = link?.startsWith('https') == true;
      final action = find.text(
        valid ? 'Lanjut ke Xendit' : 'Butuh bantuan?  Chat CS',
      );
      await tester.scrollUntilVisible(
        action,
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.pumpAndSettle();
      if (!valid) expect(find.text('Lanjut ke Xendit'), findsNothing);
      await tester.tap(action);
      await tester.pumpAndSettle();
      if (valid) {
        expect(payments.last.checkout.toString(), link);
        expect(payments.length, 2);
      } else {
        expect(taps.last, 3);
      }
      await show(SettingsTab(onGuide: () => taps.add(0)));
      expect(find.text('089812347819'), findsNothing);
      expect(find.textContaining('7819'), findsOneWidget);
      expect(find.text('Paket internet'), findsOneWidget);
      await tester.ensureVisible(find.text('Panduan aplikasi'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Panduan aplikasi'));
      expect(taps.last, 0);
      await tester.ensureVisible(find.text('Keluar dari akun'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Keluar dari akun'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();
      await show(HistoryTab(onPay: payments.add));
      if (link?.startsWith('https') == true) {
        await tester.tap(find.text('Bayar'));
        expect(payments.length, 3);
      }
      await tester.tap(find.text('Lunas'));
      await tester.pumpAndSettle();
      await show(TicketTab(onGoToChat: () {}));
      await tester.tap(find.text('Aktif'));
      await tester.pumpAndSettle();
    });
  }
}
