import 'package:flutter/material.dart';
import 'package:flutter_app/widgets/portal_panel.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Portal panel handles one tap anywhere inside its padding', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PortalPanel(
            onTap: () => taps++,
            child: const Text('Detail tiket'),
          ),
        ),
      ),
    );
    final corner = tester.getTopLeft(find.byType(PortalPanel));
    await tester.tapAt(corner + const Offset(10, 20));
    await tester.pumpAndSettle();
    expect(taps, 1);
  });
}
