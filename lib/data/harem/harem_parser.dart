import '../../domain/asset_kind.dart';
import '../../domain/models.dart';

/// Harem Altın ürün kodları ile portföy türleri arasındaki eşleşme.
///
/// - Gram altın: `ALTIN` (has altın, 24 ayar). 22 ayar ayrı bir türdür: `AYAR22` (gram).
/// - Çeyrek, yarım, tam: güncel yıl sikkeleri (`*_YENI`). Eski sikkeler (`*_ESKI`) kullanılmaz.
/// - Gümüş: `GUMUSTRY` (gram, TL). Dolar bazlı `XAGUSD` ve `GUMUSUSD` kullanılmaz.
const Map<AssetKind, String> haremCodes = {
  AssetKind.gramGold: 'ALTIN',
  AssetKind.gold22: 'AYAR22',
  AssetKind.quarterGold: 'CEYREK_YENI',
  AssetKind.halfGold: 'YARIM_YENI',
  AssetKind.fullGold: 'TEK_YENI',
  AssetKind.silver: 'GUMUSTRY',
  AssetKind.usd: 'USDTRY',
  AssetKind.eur: 'EURTRY',
  AssetKind.gbp: 'GBPTRY',
};

/// Ons altın (USD) yalnızca Piyasa ekranında gösterilir.
const String haremOnsCode = 'ONS';

final Map<String, AssetKind> _kindByCode = {
  for (final e in haremCodes.entries) e.value: e.key,
};

/// Bir akış olayından çıkarılan fiyatlar.
class HaremSnapshot {
  const HaremSnapshot(this.quotes, this.ons);

  final Map<AssetKind, Quote> quotes;
  final Quote? ons;

  bool get isEmpty => quotes.isEmpty && ons == null;
}

/// Sayıyı okur. Sayı ya da metin gelebilir:
/// - `4148.25`, `'4148.25'` → noktalı metin ondalık sayılır (makine biçimi)
/// - `'4.148,25'`, `'41,18'` → virgül varsa Türkçe biçimdir (nokta binlik)
/// Geçersiz, boş ya da sonsuz değerde `null` döner.
double? parseHaremNumber(Object? value) {
  if (value is num) return value.isFinite ? value.toDouble() : null;
  if (value is! String) return null;
  var s = value.trim();
  if (s.isEmpty) return null;
  if (s.contains(',')) s = s.replaceAll('.', '').replaceAll(',', '.');
  final d = double.tryParse(s);
  return (d != null && d.isFinite) ? d : null;
}

final RegExp _haremTime = RegExp(
  r'^(\d{2})-(\d{2})-(\d{4}) (\d{2}):(\d{2}):(\d{2})$',
);

/// Satırdaki `tarih` alanını (`'28-11-2026 00:08:30'`, Türkiye saati) cihazın
/// yerel saati sayarak okur. Başka biçimde ya da olmayan bir tarihte `null` döner.
DateTime? parseHaremTime(Object? value) {
  if (value is! String) return null;
  final match = _haremTime.firstMatch(value.trim());
  if (match == null) return null;
  final p = [for (var i = 1; i <= 6; i++) int.parse(match.group(i)!)];
  final time = DateTime(p[2], p[1], p[0], p[3], p[4], p[5]);
  // DateTime taşan değerleri sonraki aya kaydırır (31 Şubat gibi).
  return time.day == p[0] && time.month == p[1] ? time : null;
}

/// Bir `price_changed` olayını fiyatlara çevirir. Beklenmeyen biçimde çökmez,
/// boş sonuç döner. Bozuk ya da sıfır/negatif fiyatlı satır atlanır, diğerleri
/// korunur. Günlük değişim sitedeki gibi satış fiyatının kapanışa göre farkıdır.
HaremSnapshot parseHaremEvent(Object? event, {required DateTime receivedAt}) {
  final quotes = <AssetKind, Quote>{};
  Quote? ons;
  if (event is! Map) return HaremSnapshot(quotes, ons);
  final data = event['data'];
  if (data is! Map) return HaremSnapshot(quotes, ons);

  for (final entry in data.entries) {
    final row = entry.value;
    if (row is! Map) continue;
    final code = (row['code'] ?? entry.key).toString();
    final kind = _kindByCode[code];
    if (kind == null && code != haremOnsCode) continue;

    final buy = parseHaremNumber(row['alis']);
    final sell = parseHaremNumber(row['satis']);
    if (buy == null || sell == null || buy <= 0 || sell <= 0) continue;
    final close = parseHaremNumber(row['kapanis']);
    final change = (close != null && close > 0)
        ? 100 * (sell - close) / close
        : 0.0;

    final quote = Quote(
      symbol: code,
      buy: buy,
      sell: sell,
      changePercent: change,
      updatedAt: receivedAt,
      sourceTime: parseHaremTime(row['tarih']),
    );
    if (kind != null) {
      quotes[kind] = quote;
    } else {
      ons = quote;
    }
  }
  return HaremSnapshot(quotes, ons);
}
