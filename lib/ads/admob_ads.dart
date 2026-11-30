import 'dart:async';

import 'package:app_tracking_transparency/app_tracking_transparency.dart';
import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme.dart';
import 'ad_config.dart';
import 'ads.dart';

/// Google AdMob ile banner ve tam ekran (geçiş) reklamı.
class AdMobAds implements Ads {
  AdMobAds(this.units);

  final AdUnits units;

  /// SDK hazır olunca `true`: banner ancak o zaman istenir.
  final ValueNotifier<bool> _ready = ValueNotifier(false);

  Future<void>? _starting;
  InterstitialAd? _interstitial;
  bool _loadingInterstitial = false;

  @override
  Future<void> start() => _starting ??= _start();

  Future<void> _start() async {
    try {
      await _askConsent();
      await _askTracking();
      if (!await _mayRequestAds()) return;
      await MobileAds.instance.initialize();
      _ready.value = true;
      _loadInterstitial();
    } catch (e) {
      debugPrint('Reklamlar başlatılamadı: $e');
    }
  }

  /// Google'ın izin penceresi (Avrupa'daki kullanıcılar). Pencere AdMob'da
  /// "Gizlilik ve mesajlaşma" altında yayımlanmışsa ve gerekiyorsa çıkar.
  Future<void> _askConsent() {
    final done = Completer<void>();
    ConsentInformation.instance.requestConsentInfoUpdate(
      ConsentRequestParameters(),
      () async {
        await ConsentForm.loadAndShowConsentFormIfRequired((error) {
          if (error != null) debugPrint('İzin penceresi: ${error.message}');
          if (!done.isCompleted) done.complete();
        });
      },
      (error) {
        debugPrint('İzin bilgisi alınamadı: ${error.message}');
        if (!done.isCompleted) done.complete();
      },
    );
    return done.future;
  }

  /// iOS'un "takip izni" penceresi. Reddedilirse reklamlar yine gösterilir,
  /// yalnızca kişiselleştirilmez.
  Future<void> _askTracking() async {
    if (defaultTargetPlatform != TargetPlatform.iOS) return;
    final status = await AppTrackingTransparency.trackingAuthorizationStatus;
    if (status != TrackingStatus.notDetermined) return;
    // iOS pencereyi yalnızca uygulama tam olarak öne geldikten sonra gösterir.
    await Future<void>.delayed(const Duration(seconds: 1));
    await AppTrackingTransparency.requestTrackingAuthorization();
  }

  /// Gerekli izin alınmadıysa reklam istenmez. Durum bilinmiyorsa (AdMob'da
  /// henüz izin penceresi tanımlanmamışsa) istenir; Google sınırlamayı kendisi
  /// uygular.
  Future<bool> _mayRequestAds() async {
    if (await ConsentInformation.instance.canRequestAds()) return true;
    final status = await ConsentInformation.instance.getConsentStatus();
    return status == ConsentStatus.unknown;
  }

  void _loadInterstitial() {
    if (_loadingInterstitial || _interstitial != null) return;
    _loadingInterstitial = true;
    InterstitialAd.load(
      adUnitId: units.interstitial,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _loadingInterstitial = false;
          _interstitial = ad;
        },
        onAdFailedToLoad: (error) {
          _loadingInterstitial = false;
          debugPrint('Geçiş reklamı yüklenemedi: ${error.message}');
        },
      ),
    );
  }

  @override
  void showInterstitial() {
    final ad = _interstitial;
    if (ad == null) {
      if (_ready.value) _loadInterstitial();
      return;
    }
    _interstitial = null;
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        _loadInterstitial();
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        debugPrint('Geçiş reklamı gösterilemedi: ${error.message}');
        ad.dispose();
        _loadInterstitial();
      },
    );
    ad.show();
  }

  @override
  Widget banner() => _AdMobBanner(ready: _ready, unitId: units.banner);
}

class _AdMobBanner extends StatefulWidget {
  const _AdMobBanner({required this.ready, required this.unitId});

  final ValueListenable<bool> ready;
  final String unitId;

  @override
  State<_AdMobBanner> createState() => _AdMobBannerState();
}

class _AdMobBannerState extends State<_AdMobBanner> {
  BannerAd? _ad;
  bool _loaded = false;
  Timer? _retry;

  @override
  void initState() {
    super.initState();
    widget.ready.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    widget.ready.removeListener(_load);
    _retry?.cancel();
    _ad?.dispose();
    super.dispose();
  }

  void _load() {
    if (!widget.ready.value || _ad != null || !mounted) return;
    _ad = BannerAd(
      size: AdSize.banner,
      adUnitId: widget.unitId,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (_) {
          if (mounted) setState(() => _loaded = true);
        },
        onAdFailedToLoad: (ad, error) {
          debugPrint('Banner yüklenemedi: ${error.message}');
          ad.dispose();
          if (!mounted) return;
          setState(() {
            _ad = null;
            _loaded = false;
          });
          _retry?.cancel();
          _retry = Timer(const Duration(minutes: 1), _load);
        },
      ),
    )..load();
  }

  @override
  Widget build(BuildContext context) {
    final ad = _ad;
    if (ad == null || !_loaded) return const SizedBox.shrink();
    // Boşluk ve çizgi, alt menüye yanlışlıkla dokunmayı reklamdan ayırır.
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 8),
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.hairline)),
      ),
      child: SizedBox(
        width: ad.size.width.toDouble(),
        height: ad.size.height.toDouble(),
        child: AdWidget(ad: ad),
      ),
    );
  }
}
