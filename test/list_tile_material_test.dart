import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasirapotek_kelompok5/pages/form_produk_page.dart';
import 'package:kasirapotek_kelompok5/pages/profil_toko_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('ProfilTokoPage ListTile tidak memicu warning Material/ink splash', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final logs = <String>[];
    final originalDebugPrint = debugPrint;
    debugPrint = (String? message, {int? wrapWidth}) {
      if (message != null) logs.add(message);
    };

    try {
      await tester.pumpWidget(const MaterialApp(home: ProfilTokoPage()));
      await tester.pumpAndSettle();

      expect(find.byType(ListTile), findsOneWidget);
      expect(
        logs.any((m) => m.contains('ListTile background color or ink splashes')),
        isFalse,
      );
    } finally {
      debugPrint = originalDebugPrint;
    }
  });

  testWidgets(
    'FormProdukPage SwitchListTile tidak memicu warning Material/ink splash',
    (tester) async {
      final logs = <String>[];
      final originalDebugPrint = debugPrint;
      debugPrint = (String? message, {int? wrapWidth}) {
        if (message != null) logs.add(message);
      };

      try {
        await tester.pumpWidget(const MaterialApp(home: FormProdukPage()));
        await tester.pumpAndSettle();

        final switchTile = find.byType(SwitchListTile);
        expect(switchTile, findsOneWidget);
        await tester.ensureVisible(switchTile);
        await tester.tap(switchTile);
        await tester.pumpAndSettle();

        expect(
          logs.any(
            (m) => m.contains('ListTile background color or ink splashes'),
          ),
          isFalse,
        );
      } finally {
        debugPrint = originalDebugPrint;
      }
    },
  );
}
