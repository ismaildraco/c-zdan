// App Store ekran görüntülerini uygulamanın gerçek ekranlarından üretir.
//
//     flutter test tool/magaza_gorselleri_test.dart
//     .\tool\gorselleri_duzle.ps1     (PNG'lerdeki saydamlık kanalını kaldırır)
//
// Yazı tipi olarak tool/fonts/ altında Inter-Regular, -Medium, -SemiBold ve
// -Bold .ttf dosyaları gerekir (Google Fonts'tan, OFL lisansı; depoya girmez).
// Çıktı: docs/magaza/ekran-goruntuleri/ (1320 x 2868, iPhone 6,9").
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:cuzdan/app.dart';
import 'package:cuzdan/data/auth_repository.dart';
import 'package:cuzdan/data/price_feed.dart';
import 'package:cuzdan/domain/asset_kind.dart';
import 'package:cuzdan/domain/models.dart';
import 'package:cuzdan/state/auth_controller.dart';
import 'package:cuzdan/state/market_controller.dart';
import 'package:cuzdan/state/portfolio_controller.dart';
import 'package:cuzdan/state/settings_controller.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../test/support/app_harness.dart' show MemoryHoldingsRepository;

const _outDir = 'docs/magaza/ekran-goruntuleri';

/// Örnek fiyatlar (gerçek piyasa verisi değildir).
const _base = <AssetKind, (String, double, double, double)>{
  // sembol, alış, makas, günlük değişim %
  AssetKind.gramGold: ('GRAM', 4148, 4, 0.84),
  AssetKind.gold22: ('AYAR22', 3780, 120, 0.82),
  AssetKind.silver: ('GUMUS', 52.40, 1.20, 0.45),
  AssetKind.quarterGold: ('CEYREK', 6940, 20, 0.79),
  AssetKind.halfGold: ('YARIM', 13880, 40, 0.80),
  AssetKind.fullGold: ('TAM', 27760, 80, 0.78),
  AssetKind.usd: ('USD', 41.18, 0.04, 0.21),
  AssetKind.eur: ('EUR', 48.06, 0.08, -0.12),
  AssetKind.gbp: ('GBP', 55.24, 0.12, 0.33),
};

class _DemoFeed implements PriceFeed {
  final _quotes = StreamController<Map<AssetKind, Quote>>.broadcast(sync: true);
  final _ons = StreamController<Quote>.broadcast(sync: true);

  @override
  String get sourceName => 'Canlı fiyatlar';

  @override
  Stream<Map<AssetKind, Quote>> get quotes => _quotes.stream;

  @override
  Stream<Quote> get ons => _ons.stream;

  /// `step` 0..59: grafik için dalgalı bir yürüyüş, son adımda tam taban fiyat.
  void tick(int step, {double? gramChange}) {
    final now = DateTime.now();
    final m = <AssetKind, Quote>{};
    var i = 0;
    for (final e in _base.entries) {
      final (symbol, buy, spread, change) = e.value;
      i++;
      final wave = (step - 59) / 59 * 0.012 * -1;
      final ripple =
          0.004 * _sin(step / 4.0 + i) + 0.002 * _sin(step / 1.7 + i);
      final price = buy * (1 + wave + ripple * (step == 59 ? 0 : 1));
      m[e.key] = Quote(
        symbol: symbol,
        buy: step == 59 ? buy : price,
        sell: (step == 59 ? buy : price) + spread,
        changePercent: e.key == AssetKind.gramGold && gramChange != null
            ? gramChange
            : change,
        updatedAt: now,
      );
    }
    _quotes.add(m);
    _ons.add(
      Quote(
        symbol: 'ONS',
        buy: 3120.40,
        sell: 3121.40,
        changePercent: -0.15,
        updatedAt: now,
      ),
    );
  }

  @override
  void dispose() {
    _quotes.close();
    _ons.close();
  }
}

double _sin(double x) {
  // Küçük, bağımlılıksız sinüs (dart:math içe aktarmadan).
  const twoPi = 6.283185307179586;
  var v = x % twoPi;
  if (v > 3.141592653589793) v -= twoPi;
  final v2 = v * v;
  return v * (1 - v2 / 6 * (1 - v2 / 20 * (1 - v2 / 42 * (1 - v2 / 72))));
}

Future<void> _loadInter() async {
  final loader = FontLoader('Inter');
  for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
    final file = File('tool/fonts/Inter-$weight.ttf');
    if (!file.existsSync()) {
      fail('${file.path} yok. Inter yazı tipini tool/fonts/ altına koy.');
    }
    loader.addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
  }
  await loader.load();

  // flutter test simge yazı tipini yüklemez; Flutter SDK'sındakini ver.
  final root = Platform.environment['FLUTTER_ROOT'];
  final icons = File(
    '$root/bin/cache/artifacts/material_fonts/materialicons-regular.otf',
  );
  if (root == null || !icons.existsSync()) {
    fail('Simge yazı tipi bulunamadı (FLUTTER_ROOT=$root).');
  }
  final iconLoader = FontLoader('MaterialIcons')
    ..addFont(Future.value(ByteData.sublistView(icons.readAsBytesSync())));
  await iconLoader.load();
}

Future<ui.Image> _capture(WidgetTester tester, GlobalKey key) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(key));
  final image = await tester.runAsync(() => boundary.toImage(pixelRatio: 3));
  return image!;
}

Future<void> _savePng(WidgetTester tester, ui.Image image, String name) async {
  final bytes = await tester.runAsync(
    () => image.toByteData(format: ui.ImageByteFormat.png),
  );
  File('$_outDir/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
}

const _ink = Color(0xFF10211C);

/// Telefonun durum çubuğu ve alttaki çizgi (uygulama bunları çizmez).
class _SystemChrome extends StatelessWidget {
  const _SystemChrome();

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(
      fontFamily: 'Inter',
      fontSize: 16,
      fontWeight: FontWeight.w600,
      color: _ink,
      decoration: TextDecoration.none,
    );
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Stack(
        children: [
          const Positioned(
            left: 34,
            top: 18,
            child: Text('9:41', style: style),
          ),
          const Positioned(
            right: 28,
            top: 17,
            child: Row(
              children: [
                Icon(Icons.signal_cellular_alt_rounded, size: 18, color: _ink),
                SizedBox(width: 5),
                Icon(Icons.wifi_rounded, size: 18, color: _ink),
                SizedBox(width: 5),
                Icon(Icons.battery_full_rounded, size: 22, color: _ink),
              ],
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 8,
            child: Center(
              child: Container(
                width: 134,
                height: 5,
                decoration: BoxDecoration(
                  color: _ink.withValues(alpha: 0.9),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

Widget _marketingFrame(ui.Image shot, String title, String subtitle, Key key) {
  const white = Color(0xFFFFFFFF);
  return RepaintBoundary(
    key: key,
    child: Directionality(
      textDirection: TextDirection.ltr,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF175244), Color(0xFF092A22)],
          ),
        ),
        child: Stack(
          children: [
            Positioned(
              left: 30,
              right: 30,
              top: 62,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 34,
                      height: 1.15,
                      fontWeight: FontWeight.w700,
                      color: white,
                      decoration: TextDecoration.none,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 17,
                      height: 1.35,
                      fontWeight: FontWeight.w500,
                      color: Color(0xFFE0BE6A),
                      decoration: TextDecoration.none,
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              left: 44,
              right: 44,
              top: 180,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(40),
                  border: Border.all(
                    color: white.withValues(alpha: 0.28),
                    width: 3,
                  ),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(37),
                  child: RawImage(
                    image: shot,
                    fit: BoxFit.fitWidth,
                    filterQuality: FilterQuality.high,
                    alignment: Alignment.topCenter,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('mağaza ekran görüntülerini üretir', (tester) async {
    await _loadInter();
    // ignore: invalid_use_of_visible_for_testing_member
    SharedPreferences.setMockInitialValues({});
    Directory(_outDir).createSync(recursive: true);

    final feed = _DemoFeed();
    final market = MarketController(feed);
    final repo = FakeAuthRepository();
    await repo.signUp(
      firstName: 'Ayşe',
      lastName: 'Yılmaz',
      email: 'ayse@ornek.com',
      password: 'ornek-sifre',
    );
    final holdings = MemoryHoldingsRepository();
    await holdings.save(const [
      Holding(id: '1', kind: AssetKind.gramGold, amount: 85, note: 'Birikim'),
      Holding(id: '2', kind: AssetKind.quarterGold, amount: 24, note: ''),
      Holding(id: '3', kind: AssetKind.usd, amount: 3500, note: 'Tatil'),
      Holding(id: '4', kind: AssetKind.eur, amount: 1200, note: ''),
      Holding(id: '5', kind: AssetKind.silver, amount: 2000, note: ''),
    ]);
    final portfolio = PortfolioController(holdings, market);
    final auth = AuthController(repo);
    await portfolio.load();
    await auth.restore();
    for (var step = 0; step < 60; step++) {
      feed.tick(step);
    }

    tester.view.physicalSize = const Size(1320, 2868);
    tester.view.devicePixelRatio = 3;
    tester.view.padding = const FakeViewPadding(top: 177, bottom: 102);
    tester.view.viewPadding = const FakeViewPadding(top: 177, bottom: 102);
    addTearDown(tester.view.reset);
    addTearDown(market.dispose);

    final appKey = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(
        key: appKey,
        child: Stack(
          textDirection: TextDirection.ltr,
          children: [
            CuzdanApp(
              auth: auth,
              market: market,
              portfolio: portfolio,
              settings: SettingsController(),
              useGoogleFonts: false,
              fontFamily: 'Inter',
            ),
            const Positioned.fill(child: IgnorePointer(child: _SystemChrome())),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();

    final shots = <(String, String, String, ui.Image)>[];
    Future<void> grab(String name, String title, String subtitle) async {
      shots.add((name, title, subtitle, await _capture(tester, appKey)));
    }

    void back() =>
        tester.state<NavigatorState>(find.byType(Navigator).first).pop();

    // 1. Portföy
    await grab(
      '1-portfoy',
      'Altının, dövizin\ntek ekranda',
      'Elindekilerin toplam değeri anında hesaplanır',
    );

    // 2. Piyasa
    await tester.tap(find.byKey(const Key('nav-piyasa')));
    await tester.pumpAndSettle();
    await grab(
      '2-piyasa',
      'Canlı piyasa\nfiyatları',
      'Gram, çeyrek, ons, gümüş ve dövizler',
    );

    // 3. Fiyat grafiği
    await tester.tap(find.byKey(const Key('nav-portfoy')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Gram Altın').first);
    await tester.pumpAndSettle();
    await grab(
      '3-detay',
      'Fiyatın seyrini\ngrafikte izle',
      'Günlük değişim ve fiyat grafiği bir arada',
    );
    back();
    await tester.pumpAndSettle();

    // 4. Varlık ekle
    await tester.tap(find.byKey(const Key('nav-ekle')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('tur-gramGold')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('miktar')), '50');
    await tester.enterText(find.byKey(const Key('not')), 'Birikim');
    await tester.pumpAndSettle();
    await grab(
      '4-varlik-ekle',
      'Saniyeler içinde\nvarlık ekle',
      'Türü seç, miktarı yaz; değeri anında gör',
    );
    back();
    await tester.pumpAndSettle();

    // 5. Fiyat uyarısı
    feed.tick(59, gramChange: 2.6);
    await tester.pumpAndSettle();
    await grab(
      '5-uyari',
      'Büyük harekette\nuyarı al',
      'Eşik aşılınca uyarı kartı çıkar',
    );

    // Çerçeveleri oluştur ve kaydet.
    final frameKey = GlobalKey();
    for (final (name, title, subtitle, shot) in shots) {
      await tester.pumpWidget(_marketingFrame(shot, title, subtitle, frameKey));
      await tester.pump();
      final framed = await _capture(tester, frameKey);
      await _savePng(tester, framed, name);
      framed.dispose();
      shot.dispose();
    }
  }, timeout: const Timeout(Duration(minutes: 5)));
}
