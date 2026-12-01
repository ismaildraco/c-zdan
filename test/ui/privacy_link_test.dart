import 'package:cuzdan/core/links.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show Key, ListView, Offset;

import '../support/app_harness.dart';

void main() {
  Future<void> openRow(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('nav-ayarlar')));
    await tester.pumpAndSettle();
    final row = find.byKey(const Key('gizlilik'));
    await tester.dragUntilVisible(
      row,
      find.byType(ListView),
      const Offset(0, -200),
    );
    await tester.pumpAndSettle();
    await tester.tap(row);
    await tester.pumpAndSettle();
  }

  test('politika adresi yayımlanan sayfadır', () {
    expect(
      privacyPolicyUrl.toString(),
      'https://github.com/ismaildraco/c-zdan/blob/main/docs/gizlilik-politikasi.md',
    );
  });

  testWidgets('Ayarlar’daki satır gizlilik politikasını açar', (tester) async {
    final opened = <Uri>[];
    await pumpApp(
      tester,
      signedIn: true,
      openLink: (url) async {
        opened.add(url);
        return true;
      },
    );

    await openRow(tester);

    expect(opened, [privacyPolicyUrl]);
    expect(find.textContaining('Bağlantı açılamadı'), findsNothing);
  });

  for (final c in <(String, Future<bool> Function(Uri))>[
    ('açılamazsa', (_) async => false),
    ('hata verirse', (_) async => throw Exception('tarayıcı yok')),
  ]) {
    testWidgets('bağlantı ${c.$1} adres ekranda yazılır', (tester) async {
      await pumpApp(tester, signedIn: true, openLink: c.$2);

      await openRow(tester);

      expect(find.textContaining('Bağlantı açılamadı'), findsOneWidget);
      expect(find.textContaining('$privacyPolicyUrl'), findsOneWidget);
    });
  }
}
