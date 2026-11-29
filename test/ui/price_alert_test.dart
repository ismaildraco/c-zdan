import 'package:cuzdan/domain/asset_kind.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart'
    show ChoiceChip, Key, SwitchListTile;
import 'package:shared_preferences/shared_preferences.dart';

import '../support/app_harness.dart';
import '../support/test_feed.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<void> tapKey(WidgetTester tester, String key) async {
    await tester.tap(find.byKey(Key(key)));
    await tester.pumpAndSettle();
  }

  Future<Harness> pumpWithGold(WidgetTester tester, double change) async {
    final h = await pumpApp(tester, signedIn: true);
    await h.portfolio.add(AssetKind.gramGold, 10, '');
    h.feed.push({
      AssetKind.gramGold: quote(
        'ALTIN',
        4000,
        change: change,
        at: DateTime.now(),
      ),
    });
    await tester.pumpAndSettle();
    return h;
  }

  testWidgets('eşiği geçen değişim uyarı kartında görünür', (tester) async {
    await pumpWithGold(tester, 2.4);

    expect(find.text('Fiyat uyarısı'), findsOneWidget);
    expect(find.text('Gram Altın bugün %2,40 yükseldi'), findsOneWidget);
    expect(find.text('Alış ₺ 4.000,00'), findsOneWidget);
  });

  testWidgets('düşüş de bildirilir ve her sekmede görünür', (tester) async {
    await pumpWithGold(tester, -3);

    await tapKey(tester, 'nav-piyasa');
    expect(find.text('Gram Altın bugün %3,00 düştü'), findsOneWidget);
  });

  testWidgets('küçük değişimde kart yoktur', (tester) async {
    await pumpWithGold(tester, 0.8);

    expect(find.text('Fiyat uyarısı'), findsNothing);
  });

  testWidgets('Tamam kartı kapatır', (tester) async {
    await pumpWithGold(tester, 2.4);
    await tapKey(tester, 'uyari-kapat');

    expect(find.text('Fiyat uyarısı'), findsNothing);
  });

  testWidgets('anahtar açık başlar; kapatılınca kart ve eşik gider', (
    tester,
  ) async {
    await pumpWithGold(tester, 2.4);
    await tapKey(tester, 'nav-ayarlar');

    final tile = find.byKey(const Key('bildirim'));
    expect(tester.widget<SwitchListTile>(tile).value, isTrue);
    expect(find.text('Değişim eşiği'), findsOneWidget);

    await tapKey(tester, 'bildirim');
    expect(find.text('Fiyat uyarısı'), findsNothing);
    expect(find.text('Değişim eşiği'), findsNothing);
  });

  testWidgets('eşik Ayarlar ekranından değiştirilir', (tester) async {
    await pumpWithGold(tester, 0.8);
    await tapKey(tester, 'nav-ayarlar');

    ChoiceChip chip(String key) =>
        tester.widget<ChoiceChip>(find.byKey(Key(key)));
    expect(chip('esik-2').selected, isTrue);

    await tapKey(tester, 'esik-0.5');
    expect(chip('esik-0.5').selected, isTrue);
    expect(find.text('Gram Altın bugün %0,80 yükseldi'), findsOneWidget);
  });

  testWidgets('çıkış yapınca giriş ekranında uyarı kalmaz', (tester) async {
    final h = await pumpWithGold(tester, 2.4);
    await h.auth.signOut();
    await tester.pumpAndSettle();

    expect(find.text('Fiyat uyarısı'), findsNothing);
  });
}
