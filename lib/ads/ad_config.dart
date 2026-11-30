import 'package:flutter/foundation.dart' show TargetPlatform;

/// Bir platformdaki reklam birimi kimlikleri. Bunlar gizli değildir.
class AdUnits {
  const AdUnits({required this.banner, required this.interstitial});

  /// Portföy, Piyasa ve Ayarlar'ın altındaki şerit.
  final String banner;

  /// Yeni varlık eklendikten sonraki tam ekran reklam.
  final String interstitial;
}

/// Hangi reklam birimlerinin kullanılacağı, derleme sırasında verilir:
///
///     flutter run --dart-define=ADS=live
///
/// `test` (varsayılan): Google'ın deneme birimleri. `live`: AdMob'daki gerçek
/// birimler. `off`: reklam yok.
///
/// Geliştirirken ve TestFlight'ta `test` kullan: kendi gerçek reklamına
/// dokunmak AdMob hesabının askıya alınmasına yol açabilir.
class AdConfig {
  const AdConfig({this.mode = 'test'});

  final String mode;

  static const AdConfig fromEnvironment = AdConfig(
    mode: String.fromEnvironment('ADS', defaultValue: 'test'),
  );

  static const iosTest = AdUnits(
    banner: 'ca-app-pub-3940256099942544/2934735716',
    interstitial: 'ca-app-pub-3940256099942544/4411468910',
  );

  static const androidTest = AdUnits(
    banner: 'ca-app-pub-3940256099942544/6300978111',
    interstitial: 'ca-app-pub-3940256099942544/1033173712',
  );

  /// AdMob'daki "Yastık Altım" iOS uygulaması. Uygulama kimliği Info.plist'te.
  static const iosLive = AdUnits(
    banner: 'ca-app-pub-9488860514529599/7109806894',
    interstitial: 'ca-app-pub-9488860514529599/1832274537',
  );

  /// Reklam gösterilmeyecekse `null`. Tanınmayan değer deneme birimlerine döner.
  /// AdMob'da henüz Android uygulaması yok: Android her zaman deneme birimi alır.
  AdUnits? unitsFor(TargetPlatform platform) {
    final choice = mode.trim().toLowerCase();
    if (choice == 'off') return null;
    return switch (platform) {
      TargetPlatform.iOS => choice == 'live' ? iosLive : iosTest,
      TargetPlatform.android => androidTest,
      _ => null,
    };
  }
}
