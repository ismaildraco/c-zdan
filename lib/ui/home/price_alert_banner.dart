import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../domain/asset_kind.dart';
import '../../domain/price_alert.dart';
import '../../state/alerts_controller.dart';

/// Alt menünün üstünde duran fiyat uyarısı kartı. Uyarı yoksa yer kaplamaz.
class PriceAlertBanner extends StatelessWidget {
  const PriceAlertBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final alerts = context.watch<AlertsController>();
    final pending = alerts.pending;
    if (pending.isEmpty) return const SizedBox.shrink();

    return Semantics(
      liveRegion: true,
      container: true,
      child: Container(
        margin: const EdgeInsets.fromLTRB(12, 8, 12, 8),
        padding: const EdgeInsets.fromLTRB(14, 6, 6, 12),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.gold),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.notifications_active_outlined,
                  size: 20,
                  color: AppColors.ink,
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Fiyat uyarısı',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                  ),
                ),
                TextButton(
                  key: const Key('uyari-kapat'),
                  onPressed: alerts.dismiss,
                  style: TextButton.styleFrom(foregroundColor: AppColors.green),
                  child: const Text('Tamam'),
                ),
              ],
            ),
            // Çok sayıda uyarı ekranı kaplamasın: liste kendi içinde kayar.
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 132),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [for (final alert in pending) _AlertRow(alert)],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AlertRow extends StatelessWidget {
  const _AlertRow(this.alert);

  final PriceAlert alert;

  @override
  Widget build(BuildContext context) {
    final fx = alert.kind.group == AssetGroup.fx;
    final price = fx ? '₺ ${formatRate(alert.price)}' : formatTry(alert.price);
    return Padding(
      padding: const EdgeInsets.only(top: 4, right: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${alert.kind.label} bugün ${formatPercent(alert.changePercent)} '
            '${alert.rising ? 'yükseldi' : 'düştü'}',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: alert.rising ? AppColors.up : AppColors.down,
            ),
          ),
          Text(
            'Alış $price',
            style: const TextStyle(fontSize: 12, color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}
