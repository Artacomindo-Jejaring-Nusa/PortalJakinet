import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_app/services/app_update_service.dart';
import 'package:flutter_app/widgets/app_update_notice.dart';

const android =
    'https://play.google.com/store/apps/details?id=com.ajnusa.flutter_app';
const apple = 'https://apps.apple.com/id/app/portal-ajnusa/id123456789';
AppUpdate? release(
  String version, {
  bool ios = false,
  bool force = false,
  String store = android,
}) => AppUpdate.fromSettings(
  {
    'latest_version': version,
    'force_update': force,
    'android_url': store,
    'ios_url': apple,
    'title': 'Portal Ajnusa versi baru',
    'message': 'Lihat riwayat tiket dengan lebih mudah.',
  },
  version: '2.1.8',
  build: '11',
  ios: ios,
);

void main() {
  test('Only newer versions or higher explicit builds are shown', () {
    for (final version in [
      '',
      'bad',
      '2.1.6',
      '2.1.8',
      '2.1.8+11',
      '2.1.8+9',
      '2.1.8-beta.1',
    ]) {
      expect(release(version, force: true), isNull, reason: version);
    }
    for (final version in ['2.1.8+12', 'v2.1.10', '2.2.0', '3.0.0']) {
      expect(release(version), isNotNull, reason: version);
    }
  });
  test('Store is platform specific and an invalid URL cannot lock the app', () {
    expect(release('2.2.0')!.store.toString(), android);
    expect(release('2.2.0', ios: true)!.store.toString(), apple);
    for (final url in [
      '',
      apple,
      'https://play.google.com.example.org/store/apps/details?id=bad',
      'http://play.google.com/store/apps/details?id=test',
    ]) {
      final info = release('2.2.0', force: true, store: url)!;
      expect(info.store, isNull);
      expect(info.blocking, isFalse);
    }
  });
  testWidgets(
    'Announcement refreshes the dashboard and mandatory update can be rechecked',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final stream = StreamController<void>.broadcast();
      AppUpdate? current;
      var calls = 0;
      var offline = false;
      Widget app(bool signedIn) => MaterialApp(
        builder: (_, child) => UpdateHost(
          signedIn: signedIn,
          announcements: stream.stream,
          load: () async {
            calls++;
            if (offline) throw TimeoutException('offline');
            return current;
          },
          child: child!,
        ),
        home: const Scaffold(body: SafeArea(child: ListViewForTest())),
      );
      await tester.pumpWidget(app(false));
      expect(calls, 0);
      await tester.pumpWidget(app(true));
      await tester.pumpAndSettle();
      expect(calls, 1);
      current = release('2.2.0');
      stream.add(null);
      await tester.pumpAndSettle();
      expect(find.text('Perbarui di Google Play'), findsOneWidget);
      expect(find.text('Portal Ajnusa versi baru'), findsOneWidget);
      expect(find.text('Pembaruan wajib'), findsNothing);
      current = release('2.2.0', force: true, ios: true);
      stream.add(null);
      await tester.pumpAndSettle();
      expect(find.text('Pembaruan wajib'), findsOneWidget);
      expect(find.text('Perbarui di App Store'), findsOneWidget);
      offline = true;
      await tester.tap(find.text('Periksa kembali'));
      await tester.pumpAndSettle();
      expect(find.text('Pembaruan wajib'), findsOneWidget);
      offline = false;
      current = null;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(find.text('Pembaruan wajib'), findsNothing);
      await tester.pumpWidget(app(false));
      final previous = calls;
      stream.add(null);
      await tester.pumpAndSettle();
      expect(calls, previous);
      await stream.close();
    },
  );
}

class ListViewForTest extends StatelessWidget {
  const ListViewForTest({super.key});
  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(20),
    children: const [AppUpdateNotice()],
  );
}
