import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_app/models/technician_ticket.dart';
import 'package:flutter_app/models/technician_user.dart';
import 'package:flutter_app/providers/technician_provider.dart';
import 'package:flutter_app/services/api_service.dart';
import 'package:flutter_app/screens/technician/technician_dashboard_screen.dart';
import 'package:flutter_app/screens/technician/ticket_work.dart';

class FakeBilling extends ApiService {
  final updates = <Map<String, String>>[];
  bool reject = false;
  int? requested;
  final rows = [
    for (final (index, status) in [
      'open',
      'pending_customer',
      'closed',
    ].indexed)
      TechnicianTicket.fromJson({
        'id': index + 1,
        'ticket_number': 'TK-${index + 1}',
        'title': 'Internet terputus',
        'pelanggan': {'nama': 'Rina Putri', 'alamat': 'Jl. Merpati No. 12'},
        'status': status,
        'created_at': '2026-12-14T08:15:00+07:00',
      }),
  ];
  @override
  Future<TechnicianTicketPage> getTechnicianTicketPage(
    int technicianId, {
    int page = 1,
    int pageSize = 20,
  }) async {
    requested = technicianId;
    final start = (page - 1) * pageSize;
    final end = (start + pageSize).clamp(0, rows.length);
    return TechnicianTicketPage(
      tickets: start >= rows.length ? [] : rows.sublist(start, end),
      total: rows.length,
      page: page,
      pageSize: pageSize,
    );
  }

  @override
  Future<List<TechnicianTicketAction>> getTicketWork(int id) async => [];
  @override
  Future<bool> updateTicketStatus(
    int ticketId,
    Map<String, String> fields,
  ) async {
    updates.add(fields);
    if (reject) return false;
    rows[ticketId - 1] = rows[ticketId - 1].copyWith(status: fields['status']);
    return true;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() => initializeDateFormatting('id_ID', null));
  setUp(() => SharedPreferences.setMockInitialValues({}));
  test('BillingRevaktor status and maintenance notes', () {
    final entries = ApiService.ticketWork(
      [
        {
          'new_status': 'in_progress',
          'notes': 'Tes',
          'created_at': '2026-12-14',
        },
      ],
      [
        {
          'action_description': 'Periksa kabel',
          'notes': 'Tes',
          'created_at': '2026-12-14',
        },
      ],
    );
    expect(entries.single.actionType, 'Periksa kabel');
    for (final vendor in [true, false]) {
      final data = workPayload(WorkType.pause, [
        'Alasan',
        'Besok',
        'Hubungi lagi',
      ], vendor: vendor);
      expect(data['status'], vendor ? 'pending_vendor' : 'pending_customer');
      expect(data['notes'], contains('Besok'));
    }
  });
  test('Failed status update keeps ticket open', () async {
    final api = FakeBilling()..reject = true;
    final p = TechnicianProvider(api: api)
      ..setTechnicianUser(TechnicianUser.fromJson({'id': 7}));
    await p.refreshData();
    expect(
      await p.updateTicketStatus(
        1,
        workPayload(WorkType.close, ['a', 'b', 'c']),
      ),
      false,
    );
    expect(p.tickets.first.status, 'open');
    expect(
      await p.updateTicketStatus(3, workPayload(WorkType.resume, [])),
      false,
    );
    expect(api.updates.length, 1);
  });
  testWidgets('Field dashboard, installation placeholder and ticket workflow', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 780);
    addTearDown(tester.view.reset);
    final api = FakeBilling();
    final p = TechnicianProvider(api: api)
      ..setTechnicianUser(
        TechnicianUser.fromJson({'id': 7, 'nama': 'Arif Rahman'}),
      );
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: p,
        child: const MaterialApp(home: TechnicianDashboardScreen()),
      ),
    );
    await tester.pumpAndSettle();
    Future<void> tap(String text) async {
      final target = find.text(text).last;
      await tester.ensureVisible(target);
      await tester.pumpAndSettle();
      await tester.tap(target);
      await tester.pumpAndSettle();
    }

    expect(api.requested, 7);
    expect(find.text('Halo, Arif!'), findsOneWidget);
    await tap('Instalasi');
    expect(find.text('Segera hadir'), findsOneWidget);
    expect(api.updates, isEmpty);
    await tap('Tiket');
    await tester.tap(find.byTooltip('Cari tiket'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'TK-1');
    await tester.pumpAndSettle();
    expect(find.text('TK-2'), findsNothing);
    await tester.tap(find.byTooltip('Tutup pencarian'));
    await tester.pumpAndSettle();
    await tap('Tertunda');
    expect(find.text('TK-1'), findsNothing);
    await tap('TK-2');
    await tap('Lanjutkan penanganan');
    expect(api.updates.single['status'], 'in_progress');
    await tap('Tunda tiket');
    expect(find.text('Jadwal tindak lanjut'), findsOneWidget);
    await tap('Simpan penundaan');
    expect(api.updates.length, 1);
    expect(api.updates.last['status'], 'in_progress');
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tap('Update progres');
    for (int i = 0; i < 3; i++) {
      await tester.enterText(find.byType(TextFormField).at(i), 'Progres $i');
    }
    await tap('Simpan progres');
    expect(api.updates.last['action_description'], 'Progres 0');
    await tap('Tutup tiket');
    await tap('Konfirmasi tutup tiket');
    expect(api.updates.length, 2);
    for (int i = 0; i < 3; i++) {
      await tester.enterText(find.byType(TextFormField).at(i), 'Hasil $i');
    }
    await tap('Konfirmasi tutup tiket');
    expect(api.updates.last['status'], 'closed');
    expect(api.updates.last['summary_problem'], 'Hasil 0');
    expect(find.text('Tiket ditutup'), findsOneWidget);
    await tap('Daftar tiket');
    expect(find.text('Tiket gangguan'), findsOneWidget);
  });
}
