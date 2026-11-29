import 'package:cuzdan/domain/asset_kind.dart';
import 'package:cuzdan/state/alerts_controller.dart';
import 'package:cuzdan/state/market_controller.dart';
import 'package:cuzdan/state/portfolio_controller.dart';
import 'package:cuzdan/state/settings_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/app_harness.dart';
import '../support/test_feed.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late TestFeed feed;
  late MarketController market;
  late PortfolioController portfolio;
  late SettingsController settings;
  late DateTime now;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    now = DateTime(2026, 11, 30, 14);
    feed = TestFeed();
    market = MarketController(feed);
    portfolio = PortfolioController(MemoryHoldingsRepository(), market);
    settings = SettingsController();
    await portfolio.add(AssetKind.gramGold, 10, '');
  });

  tearDown(() => market.dispose());

  Future<AlertsController> start() async {
    final alerts = AlertsController(
      market,
      portfolio,
      settings,
      now: () => now,
    );
    await alerts.load();
    return alerts;
  }

  void push(double change) => feed.push({
    AssetKind.gramGold: quote('ALTIN', 4000, change: change, at: now),
  });

  test('eşik geçilince bir kez haber verir', () async {
    final alerts = await start();
    var calls = 0;
    alerts.addListener(() => calls++);

    push(1);
    expect(alerts.pending, isEmpty);

    push(2.5);
    push(2.5);
    expect(alerts.pending.single.kind, AssetKind.gramGold);
    expect(calls, 1);
  });

  test('değişim eşiğin altına dönse de uyarı kapatılana dek durur', () async {
    final alerts = await start();
    push(2.5);
    push(1.8);

    expect(alerts.pending.single.changePercent, 2.5);
  });

  test('eşiğin üstünde kaldıkça yüzde güncellenir', () async {
    final alerts = await start();
    push(2.5);
    push(3.4);

    expect(alerts.pending.single.changePercent, 3.4);
  });

  test('kapatılan uyarı aynı gün aynı yönde tekrar çıkmaz', () async {
    final alerts = await start();
    push(2.5);
    alerts.dismiss();
    push(3.5);

    expect(alerts.pending, isEmpty);
  });

  test('kapatıldıktan sonra ters yöne geçiş yeniden haber verir', () async {
    final alerts = await start();
    push(2.5);
    alerts.dismiss();
    push(-2.2);

    expect(alerts.pending.single.rising, isFalse);
  });

  test('ertesi gün yeniden haber verir', () async {
    final alerts = await start();
    push(2.5);
    alerts.dismiss();

    now = DateTime(2026, 12, 1, 9);
    push(2.5);

    expect(alerts.pending, hasLength(1));
  });

  test('gün değişince dünkü uyarı kalkar', () async {
    final alerts = await start();
    push(2.5);

    now = DateTime(2026, 12, 1, 9);
    push(0.1);

    expect(alerts.pending, isEmpty);
  });

  test('kapatma sonraki açılışta hatırlanır', () async {
    final first = await start();
    push(2.5);
    first.dismiss();
    await pumpEventQueue();
    first.dispose();

    final second = await start();
    push(2.5);

    expect(second.pending, isEmpty);
  });

  test(
    'kapatılmadan uygulama kapanırsa sonraki açılışta yine görünür',
    () async {
      final first = await start();
      push(2.5);
      await pumpEventQueue();
      first.dispose();

      final second = await start();

      expect(second.pending, hasLength(1));
    },
  );

  test('ayar kapalıyken uyarı yoktur, açılınca hemen bakar', () async {
    final alerts = await start();
    await settings.setPriceAlerts(false);
    push(2.5);
    expect(alerts.pending, isEmpty);

    await settings.setPriceAlerts(true);
    expect(alerts.pending, hasLength(1));

    await settings.setPriceAlerts(false);
    expect(alerts.pending, isEmpty);
  });

  test('eşik değişince uyarılar yeni eşiğe göre belirlenir', () async {
    final alerts = await start();
    push(2.5);

    await settings.setAlertThreshold(3);
    expect(alerts.pending, isEmpty);

    await settings.setAlertThreshold(1);
    expect(alerts.pending, hasLength(1));
  });

  test('varlık silinince uyarısı kalkar', () async {
    final alerts = await start();
    push(2.5);

    await portfolio.remove(portfolio.holdings.single.id);

    expect(alerts.pending, isEmpty);
  });

  test('oturum kapanınca uyarılar ve kapatma kaydı silinir', () async {
    final alerts = await start();
    push(2.5);
    alerts.dismiss();

    alerts.reset();
    push(2.5);

    expect(alerts.pending, hasLength(1));
  });
}
