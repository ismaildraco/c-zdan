import 'asset_kind.dart';
import 'models.dart';
import 'portfolio.dart';

/// Ayarlar'da seçilebilen günlük değişim eşikleri (yüzde).
const List<double> alertThresholds = [0.5, 1, 2, 3, 5];
const double defaultAlertThreshold = 2;

/// Eldeki bir türün fiyatı bugün eşiği geçecek kadar değişti.
class PriceAlert {
  const PriceAlert({
    required this.kind,
    required this.changePercent,
    required this.price,
  });

  final AssetKind kind;

  /// Günlük değişim, yüzde. Negatif değer düşüş demektir.
  final double changePercent;

  /// Uyarı anındaki alış fiyatı.
  final double price;

  bool get rising => changePercent > 0;
}

/// Eldeki türlerden günlük değişimi [threshold] yüzdesine ulaşanlar, portföydeki
/// sırayla. Bugüne ait olmayan fiyat sayılmaz: piyasa kapalıyken akış önceki
/// günün değişimini göndermeye devam eder.
List<PriceAlert> dailyChangeAlerts({
  required List<Holding> holdings,
  required Map<AssetKind, Quote> quotes,
  required double threshold,
  required DateTime now,
}) {
  final alerts = <PriceAlert>[];
  for (final records in groupByKind(holdings)) {
    final kind = records.first.kind;
    final quote = quotes[kind];
    if (quote == null || quote.changePercent.abs() < threshold) continue;
    if (!_sameDay(quote.sourceTime ?? quote.updatedAt, now)) continue;
    alerts.add(
      PriceAlert(
        kind: kind,
        changePercent: quote.changePercent,
        price: quote.buy,
      ),
    );
  }
  return alerts;
}

bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;
