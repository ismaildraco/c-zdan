import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/asset_kind.dart';
import '../domain/price_alert.dart';
import 'market_controller.dart';
import 'portfolio_controller.dart';
import 'settings_controller.dart';

/// Uygulama açıkken gelen fiyatları izler ve gösterilecek uyarıları tutar.
///
/// Bir uyarı, kullanıcı kapatana dek durur. Kapatılan tür aynı gün aynı yönde
/// yeniden haber vermez; bu kayıt cihazda saklanır.
class AlertsController extends ChangeNotifier {
  AlertsController(
    this._market,
    this._portfolio,
    this._settings, {
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now {
    // Portföy, fiyat her değiştiğinde de haber verir; piyasayı ayrıca dinlemek
    // gerekmez.
    _portfolio.addListener(_evaluate);
    _settings.addListener(_evaluate);
  }

  static const _dismissedKey = 'dismissedPriceAlerts';

  final MarketController _market;
  final PortfolioController _portfolio;
  final SettingsController _settings;
  final DateTime Function() _now;

  final Map<AssetKind, PriceAlert> _pending = {};

  /// `2026-11-30|gramGold|up` biçiminde, yalnızca bugünün kayıtları tutulur.
  final Set<String> _dismissed = {};
  String? _day;
  bool _loaded = false;
  bool _disposed = false;

  List<PriceAlert> get pending => List.unmodifiable(_pending.values);

  /// Kapatma kayıtları okunmadan uyarı gösterilmez.
  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _dismissed.addAll(prefs.getStringList(_dismissedKey) ?? const []);
    } catch (_) {
      // Okunamazsa kapatılmış uyarılar yeniden görünebilir.
    }
    if (_disposed) return;
    _loaded = true;
    _evaluate();
  }

  /// Görünen uyarıların hepsini kapatır.
  void dismiss() {
    if (_pending.isEmpty) return;
    final day = _dayOf(_now());
    _dismissed.addAll([for (final a in _pending.values) _key(day, a)]);
    _pending.clear();
    notifyListeners();
    _save();
  }

  /// Oturum kapanınca: sıradaki hesap öncekinin uyarılarını görmesin.
  void reset() {
    final hadPending = _pending.isNotEmpty;
    _pending.clear();
    _dismissed.clear();
    if (hadPending) notifyListeners();
    _save();
  }

  void _evaluate() {
    if (!_loaded) return;
    var changed = false;
    final now = _now();
    final day = _dayOf(now);

    if (day != _day) {
      _day = day;
      changed = _pending.isNotEmpty;
      _pending.clear();
      _dismissed.removeWhere((key) => !key.startsWith('$day|'));
    }

    if (!_settings.priceAlerts) {
      changed = changed || _pending.isNotEmpty;
      _pending.clear();
    } else {
      final threshold = _settings.alertThreshold;
      final held = {for (final h in _portfolio.holdings) h.kind};
      _pending.removeWhere((kind, alert) {
        final drop =
            !held.contains(kind) || alert.changePercent.abs() < threshold;
        changed = changed || drop;
        return drop;
      });

      final current = dailyChangeAlerts(
        holdings: _portfolio.holdings,
        quotes: _market.quotes,
        threshold: threshold,
        now: now,
      );
      for (final alert in current) {
        if (_dismissed.contains(_key(day, alert))) continue;
        final old = _pending[alert.kind];
        if (old?.changePercent == alert.changePercent &&
            old?.price == alert.price) {
          continue;
        }
        _pending[alert.kind] = alert;
        changed = true;
      }
    }

    if (changed) notifyListeners();
  }

  String _dayOf(DateTime t) => t.toIso8601String().substring(0, 10);

  String _key(String day, PriceAlert a) =>
      '$day|${a.kind.name}|${a.rising ? 'up' : 'down'}';

  Future<void> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_dismissedKey, _dismissed.toList());
    } catch (_) {
      // Kaydedilemezse kapatma yalnızca bu oturumda geçerli kalır.
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _portfolio.removeListener(_evaluate);
    _settings.removeListener(_evaluate);
    super.dispose();
  }
}
