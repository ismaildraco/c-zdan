import 'package:cuzdan/domain/asset_kind.dart';
import 'package:cuzdan/ui/widgets/buttons.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show Key;

import '../support/app_harness.dart';
import '../support/fake_ads.dart';
import '../support/flaky_repository.dart';

void main() {
  Future<void> addUsd(WidgetTester tester, String amount) async {
    await tester.tap(find.byKey(const Key('nav-ekle')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('tur-usd')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('miktar')), amount);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(PrimaryButton, 'Portföye ekle'));
    await tester.pumpAndSettle();
  }

  testWidgets('uygulama açılınca reklamlar bir kez başlatılır', (tester) async {
    final ads = FakeAds();
    await pumpApp(tester, signedIn: true, ads: ads);

    expect(ads.starts, 1);
  });

  testWidgets('banner ana ekranda görünür, giriş ekranında görünmez', (
    tester,
  ) async {
    await pumpApp(tester, ads: FakeAds());
    expect(find.byKey(const Key('sahte-banner')), findsNothing);
  });

  testWidgets('banner üç sekmede de alt menünün üstündedir', (tester) async {
    await pumpApp(tester, signedIn: true, ads: FakeAds());

    for (final tab in ['nav-portfoy', 'nav-piyasa', 'nav-ayarlar']) {
      await tester.tap(find.byKey(Key(tab)));
      await tester.pumpAndSettle();
      final banner = find.byKey(const Key('sahte-banner'));
      expect(banner, findsOneWidget);
      expect(
        tester.getBottomLeft(banner).dy,
        lessThanOrEqualTo(tester.getTopLeft(find.byKey(Key(tab))).dy),
      );
    }
  });

  testWidgets('ilk varlık reklamsız, sonrakiler reklamlı', (tester) async {
    final ads = FakeAds();
    final h = await pumpApp(tester, signedIn: true, ads: ads);

    await addUsd(tester, '100');
    expect(h.portfolio.holdings, hasLength(1));
    expect(ads.interstitials, 0);

    await addUsd(tester, '50');
    expect(ads.interstitials, 1);

    await addUsd(tester, '25');
    expect(ads.interstitials, 2);
  });

  testWidgets('miktar düzenlemek reklam göstermez', (tester) async {
    final ads = FakeAds();
    final h = await pumpApp(tester, signedIn: true, ads: ads);
    await h.portfolio.add(AssetKind.usd, 100, '');
    await h.portfolio.add(AssetKind.eur, 10, '');
    await tester.pumpAndSettle();

    await tester.tap(find.text('Amerikan Doları'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Miktarı düzenle'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('miktar')), '200');
    await tester.pumpAndSettle();
    await tester.tap(
      find.widgetWithText(PrimaryButton, 'Değişiklikleri kaydet'),
    );
    await tester.pumpAndSettle();

    expect(ads.interstitials, 0);
  });

  testWidgets('kayıt başarısızsa reklam gösterilmez', (tester) async {
    final ads = FakeAds();
    final repo = FlakyHoldingsRepository();
    final h = await pumpApp(
      tester,
      signedIn: true,
      holdingsRepo: repo,
      ads: ads,
    );
    await h.portfolio.add(AssetKind.eur, 10, '');
    await tester.pumpAndSettle();
    repo.failing = true;

    await addUsd(tester, '100');

    expect(h.portfolio.holdings, hasLength(1));
    expect(ads.interstitials, 0);
  });
}
