import 'package:cuzdan/ads/ad_config.dart';
import 'package:cuzdan/ads/admob_ads.dart';
import 'package:cuzdan/ads/ads.dart';
import 'package:cuzdan/ads/create_ads.dart';
import 'package:flutter/foundation.dart' show TargetPlatform;
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('ayar verilmezse deneme birimleri kullanılır', () {
    const config = AdConfig();

    expect(config.unitsFor(TargetPlatform.iOS), AdConfig.iosTest);
    expect(config.unitsFor(TargetPlatform.android), AdConfig.androidTest);
  });

  test(
    'ADS=live iOS’ta gerçek birimleri, Android’de deneme birimini verir',
    () {
      const config = AdConfig(mode: 'live');

      expect(config.unitsFor(TargetPlatform.iOS), AdConfig.iosLive);
      expect(config.unitsFor(TargetPlatform.android), AdConfig.androidTest);
    },
  );

  test('tanınmayan değer gerçek reklam açmaz', () {
    const config = AdConfig(mode: 'canli');

    expect(config.unitsFor(TargetPlatform.iOS), AdConfig.iosTest);
  });

  test('deneme birimleri Google’ın yayıncı kimliğiyle başlar', () {
    for (final unit in [
      AdConfig.iosTest.banner,
      AdConfig.iosTest.interstitial,
      AdConfig.androidTest.banner,
      AdConfig.androidTest.interstitial,
    ]) {
      expect(unit, startsWith('ca-app-pub-3940256099942544/'));
    }
  });

  test('web, masaüstü ve ADS=off reklamsızdır', () {
    expect(
      createAds(const AdConfig(), isWeb: true, platform: TargetPlatform.iOS),
      isA<NoAds>(),
    );
    expect(
      createAds(
        const AdConfig(),
        isWeb: false,
        platform: TargetPlatform.windows,
      ),
      isA<NoAds>(),
    );
    expect(
      createAds(
        const AdConfig(mode: 'off'),
        isWeb: false,
        platform: TargetPlatform.iOS,
      ),
      isA<NoAds>(),
    );
  });

  test('telefonda AdMob kullanılır', () {
    final ads = createAds(
      const AdConfig(),
      isWeb: false,
      platform: TargetPlatform.iOS,
    );

    expect(ads, isA<AdMobAds>());
  });
}
