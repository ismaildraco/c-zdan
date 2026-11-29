import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/price_alert.dart';

/// Cihaza ait tercihler. Hesaba bağlı değildir, çıkış yapınca değişmez.
class SettingsController extends ChangeNotifier {
  static const _hideBalanceKey = 'hideBalance';
  static const _mergeSameKindKey = 'mergeSameKind';
  static const _priceAlertsKey = 'priceAlerts';
  static const _alertThresholdKey = 'alertThreshold';

  bool _hideBalance = false;
  bool _mergeSameKind = false;
  bool _priceAlerts = true;
  double _alertThreshold = defaultAlertThreshold;

  /// Açıksa portföy tutarları ve miktarları ekranda gizlenir.
  bool get hideBalance => _hideBalance;

  /// Açıksa aynı türdeki kayıtlar portföyde tek satırda gösterilir. Yalnızca
  /// görünümü değiştirir; kayıtlar ayrı ayrı saklanmaya devam eder.
  bool get mergeSameKind => _mergeSameKind;

  /// Açıksa eldeki varlıklardaki büyük günlük değişimler uygulama içinde bildirilir.
  bool get priceAlerts => _priceAlerts;

  /// Bildirim için gereken en küçük günlük değişim (yüzde), [alertThresholds]'tan.
  double get alertThreshold => _alertThreshold;

  /// İlk ekrandan önce beklenmeli, yoksa gizli bakiye bir an görünür.
  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _hideBalance = prefs.getBool(_hideBalanceKey) ?? false;
      _mergeSameKind = prefs.getBool(_mergeSameKindKey) ?? false;
      _priceAlerts = prefs.getBool(_priceAlertsKey) ?? true;
      final threshold = prefs.getDouble(_alertThresholdKey);
      _alertThreshold = alertThresholds.contains(threshold)
          ? threshold!
          : defaultAlertThreshold;
    } catch (_) {
      return; // Tercih okunamazsa varsayılanla devam edilir.
    }
    notifyListeners();
  }

  Future<void> setHideBalance(bool value) async {
    if (value == _hideBalance) return;
    _hideBalance = value;
    notifyListeners();
    await _save((prefs) => prefs.setBool(_hideBalanceKey, value));
  }

  Future<void> setMergeSameKind(bool value) async {
    if (value == _mergeSameKind) return;
    _mergeSameKind = value;
    notifyListeners();
    await _save((prefs) => prefs.setBool(_mergeSameKindKey, value));
  }

  Future<void> setPriceAlerts(bool value) async {
    if (value == _priceAlerts) return;
    _priceAlerts = value;
    notifyListeners();
    await _save((prefs) => prefs.setBool(_priceAlertsKey, value));
  }

  Future<void> setAlertThreshold(double value) async {
    if (value == _alertThreshold) return;
    _alertThreshold = value;
    notifyListeners();
    await _save((prefs) => prefs.setDouble(_alertThresholdKey, value));
  }

  Future<void> _save(Future<bool> Function(SharedPreferences) write) async {
    try {
      await write(await SharedPreferences.getInstance());
    } catch (_) {
      // Kaydedilemezse seçim yalnızca bu oturumda geçerli kalır.
    }
  }
}
