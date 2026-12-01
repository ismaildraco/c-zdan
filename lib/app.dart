import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'ads/ads.dart';
import 'core/links.dart';
import 'core/theme.dart';
import 'domain/asset_kind.dart';
import 'domain/models.dart';
import 'state/alerts_controller.dart';
import 'state/auth_controller.dart';
import 'ui/account/hesap_sil.dart';
import 'ui/account/profil.dart';
import 'ui/assets/detay.dart';
import 'ui/assets/varlik_ekle.dart';
import 'state/market_controller.dart';
import 'state/portfolio_controller.dart';
import 'state/settings_controller.dart';
import 'ui/auth/dogrulama.dart';
import 'ui/auth/giris.dart';
import 'ui/auth/kayit.dart';
import 'ui/auth/sifre.dart';
import 'ui/auth/sifre_gonderildi.dart';
import 'ui/auth/yeni_sifre.dart';
import 'ui/home/shell.dart';

class CuzdanApp extends StatefulWidget {
  const CuzdanApp({
    super.key,
    required this.auth,
    required this.market,
    required this.portfolio,
    required this.settings,
    this.ads = const NoAds(),
    this.openLink = openInBrowser,
    this.useGoogleFonts = true,
    this.fontFamily,
  });

  final AuthController auth;
  final MarketController market;
  final PortfolioController portfolio;
  final SettingsController settings;
  final Ads ads;
  final LinkOpener openLink;
  final bool useGoogleFonts;

  /// `useGoogleFonts` kapalıyken kullanılacak yazı tipi (mağaza görselleri).
  final String? fontFamily;

  @override
  State<CuzdanApp> createState() => _CuzdanAppState();
}

class _CuzdanAppState extends State<CuzdanApp> {
  // Oturumdaki hesabın kimliği. Değişince varlıklar o hesaba göre yeniden yüklenir.
  String? _session;
  bool _wasRecovering = false;
  final _navigatorKey = GlobalKey<NavigatorState>();
  late final AlertsController _alerts;

  @override
  void initState() {
    super.initState();
    _alerts = AlertsController(
      widget.market,
      widget.portfolio,
      widget.settings,
    )..load();
    widget.auth.addListener(_syncSession);
    _syncSession();
    // İzin pencereleri ancak ilk ekran çizildikten sonra gösterilebilir.
    WidgetsBinding.instance.addPostFrameCallback((_) => widget.ads.start());
  }

  @override
  void dispose() {
    widget.auth.removeListener(_syncSession);
    _alerts.dispose();
    super.dispose();
  }

  void _syncSession() {
    // Şifre yenileme bağlantısı başka bir ekran açıkken gelebilir: açık ekranları
    // kapat ki kök ("Yeni şifre belirle") görünsün.
    final recovering = widget.auth.recovering;
    if (recovering && !_wasRecovering) {
      _navigatorKey.currentState?.popUntil((route) => route.isFirst);
    }
    _wasRecovering = recovering;

    final id = widget.auth.user?.email;
    if (id == _session) return;
    _session = id;
    if (id == null) {
      widget.portfolio.reset();
      _alerts.reset();
    } else {
      widget.portfolio.load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthController>.value(value: widget.auth),
        ChangeNotifierProvider<MarketController>.value(value: widget.market),
        ChangeNotifierProvider<PortfolioController>.value(
          value: widget.portfolio,
        ),
        ChangeNotifierProvider<SettingsController>.value(
          value: widget.settings,
        ),
        ChangeNotifierProvider<AlertsController>.value(value: _alerts),
        Provider<Ads>.value(value: widget.ads),
        Provider<LinkOpener>.value(value: widget.openLink),
      ],
      child: MaterialApp(
        title: 'Yastık Altım',
        navigatorKey: _navigatorKey,
        debugShowCheckedModeBanner: false,
        theme: buildTheme(
          useGoogleFonts: widget.useGoogleFonts,
          fontFamily: widget.fontFamily,
        ),
        home: const _Root(),
        onGenerateRoute: _route,
      ),
    );
  }
}

/// Oturum yoksa Giriş, varsa ana ekran. Çıkış ve giriş bu kök üzerinden olur.
class _Root extends StatelessWidget {
  const _Root();

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    if (auth.recovering) return const YeniSifreScreen(recovery: true);
    return auth.user == null ? const GirisScreen() : const HomeShell();
  }
}

Route<dynamic>? _route(RouteSettings settings) {
  final Widget page;
  switch (settings.name) {
    case '/kayit':
      page = const KayitScreen();
    case '/ekle':
      page = VarlikEkleScreen(editing: settings.arguments as Holding?);
    case '/detay':
      // Tek kayıt ya da (birleştirilmiş satırdan) bir tür.
      page = switch (settings.arguments) {
        final AssetKind kind => DetayScreen.merged(kind),
        final arguments => DetayScreen(holding: arguments as Holding),
      };
    case '/profil':
      page = const ProfilScreen();
    case '/hesap-sil':
      page = const HesapSilScreen();
    case '/sifre':
      page = const SifreScreen();
    case '/sifre-degistir':
      page = const YeniSifreScreen(recovery: false);
    case '/dogrulama':
      page = DogrulamaScreen(email: settings.arguments as String);
    case '/sifre-gonderildi':
      page = SifreGonderildiScreen(email: settings.arguments as String);
    default:
      return null;
  }
  return MaterialPageRoute<void>(builder: (_) => page, settings: settings);
}
