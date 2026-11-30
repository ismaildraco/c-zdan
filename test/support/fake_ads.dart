import 'package:cuzdan/ads/ads.dart';
import 'package:material_ui/material_ui.dart';

/// Çağrıları sayan, banner yerine boş bir kutu çizen reklam servisi.
class FakeAds implements Ads {
  int starts = 0;
  int interstitials = 0;

  @override
  Future<void> start() async => starts++;

  @override
  Widget banner() => const SizedBox(key: Key('sahte-banner'), height: 50);

  @override
  void showInterstitial() => interstitials++;
}
