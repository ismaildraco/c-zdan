import 'package:material_ui/material_ui.dart';

/// Ekranların reklamla ilgili bildiği tek arayüz. Gerçeği `AdMobAds`; reklamın
/// olmadığı yerlerde (web, masaüstü, testler, `ADS=off`) [NoAds].
abstract class Ads {
  /// Gerekli izin pencerelerini gösterip reklamları hazırlar. Hata fırlatmaz.
  Future<void> start();

  /// Alt reklam şeridi. Gösterilecek reklam yoksa yer kaplamaz.
  Widget banner();

  /// Tam ekran reklam hazırsa gösterir, değilse hiçbir şey yapmaz. Beklenmez:
  /// reklam hiçbir işlemi engellemez.
  void showInterstitial();
}

class NoAds implements Ads {
  const NoAds();

  @override
  Future<void> start() async {}

  @override
  Widget banner() => const SizedBox.shrink();

  @override
  void showInterstitial() {}
}
