import 'package:flutter/foundation.dart';

import 'ad_config.dart';
import 'admob_ads.dart';
import 'ads.dart';

/// Reklam SDK'sı yalnızca iOS ve Android'de vardır; başka yerde [NoAds] döner.
Ads createAds(
  AdConfig config, {
  bool isWeb = kIsWeb,
  TargetPlatform? platform,
}) {
  final units = isWeb
      ? null
      : config.unitsFor(platform ?? defaultTargetPlatform);
  return units == null ? const NoAds() : AdMobAds(units);
}
