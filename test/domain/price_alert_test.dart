import 'package:cuzdan/domain/asset_kind.dart';
import 'package:cuzdan/domain/models.dart';
import 'package:cuzdan/domain/price_alert.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/test_feed.dart';

void main() {
  final now = DateTime(2026, 11, 30, 14);

  Holding hold(AssetKind kind, [String id = 'a']) =>
      Holding(id: id, kind: kind, amount: 1, note: '');

  List<PriceAlert> run(
    List<Holding> holdings,
    Map<AssetKind, Quote> quotes, {
    double threshold = 2,
  }) => dailyChangeAlerts(
    holdings: holdings,
    quotes: quotes,
    threshold: threshold,
    now: now,
  );

  test('eşiği geçen yükseliş ve düşüş uyarı olur', () {
    final alerts = run(
      [hold(AssetKind.gramGold), hold(AssetKind.usd, 'b')],
      {
        AssetKind.gramGold: quote('ALTIN', 4000, change: 2.4, at: now),
        AssetKind.usd: quote('USDTRY', 40, change: -3.1, at: now),
      },
    );

    expect(alerts.map((a) => a.kind), [AssetKind.gramGold, AssetKind.usd]);
    expect(alerts.first.rising, isTrue);
    expect(alerts.first.price, 4000);
    expect(alerts.last.rising, isFalse);
    expect(alerts.last.changePercent, -3.1);
  });

  test('eşiğe eşit değişim sayılır, altı sayılmaz', () {
    final quotes = {
      AssetKind.gramGold: quote('ALTIN', 4000, change: 2, at: now),
      AssetKind.usd: quote('USDTRY', 40, change: -1.99, at: now),
    };
    final alerts = run([
      hold(AssetKind.gramGold),
      hold(AssetKind.usd, 'b'),
    ], quotes);

    expect(alerts.map((a) => a.kind), [AssetKind.gramGold]);
  });

  test('elde olmayan tür için uyarı çıkmaz', () {
    final alerts = run(
      [hold(AssetKind.usd)],
      {AssetKind.gramGold: quote('ALTIN', 4000, change: 9, at: now)},
    );

    expect(alerts, isEmpty);
  });

  test('aynı türden iki kayıt tek uyarı verir', () {
    final alerts = run(
      [hold(AssetKind.gramGold), hold(AssetKind.gramGold, 'b')],
      {AssetKind.gramGold: quote('ALTIN', 4000, change: 5, at: now)},
    );

    expect(alerts, hasLength(1));
  });

  test('bugüne ait olmayan fiyat uyarı vermez', () {
    final alerts = run(
      [hold(AssetKind.gramGold)],
      {
        AssetKind.gramGold: quote(
          'ALTIN',
          4000,
          change: 5,
          at: DateTime(2026, 11, 29, 23, 59),
        ),
      },
    );

    expect(alerts, isEmpty);
  });

  test('kaynağın bildirdiği zaman eskiyse cihaza bugün gelmesi yetmez', () {
    final alerts = run(
      [hold(AssetKind.gramGold)],
      {
        AssetKind.gramGold: Quote(
          symbol: 'ALTIN',
          buy: 4000,
          sell: 4001,
          changePercent: 5,
          updatedAt: now,
          sourceTime: DateTime(2026, 11, 28, 0, 8),
        ),
      },
    );

    expect(alerts, isEmpty);
  });
}
