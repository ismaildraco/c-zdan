import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/links.dart';
import '../../core/theme.dart';
import '../../domain/price_alert.dart';
import '../../state/auth_controller.dart';
import '../../state/market_controller.dart';
import '../../state/settings_controller.dart';
import '../widgets/avatar.dart';

class AyarlarScreen extends StatefulWidget {
  const AyarlarScreen({super.key});

  @override
  State<AyarlarScreen> createState() => _AyarlarScreenState();
}

class _AyarlarScreenState extends State<AyarlarScreen> {
  // Kilit anahtarı şimdilik yalnızca ekranda durur, kaydedilmez ve bir işe
  // bağlı değildir.
  bool _lock = true;

  Future<void> _openPrivacyPolicy() async {
    final open = context.read<LinkOpener>();
    final messenger = ScaffoldMessenger.of(context);
    var opened = false;
    try {
      opened = await open(privacyPolicyUrl);
    } catch (e) {
      debugPrint('Bağlantı açılamadı: $e');
    }
    if (opened || !mounted) return;
    messenger.showSnackBar(
      SnackBar(content: Text('Bağlantı açılamadı: $privacyPolicyUrl')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthController>().user;
    final settings = context.watch<SettingsController>();
    final source = context.watch<MarketController>().sourceName;

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
        children: [
          const Text(
            'Ayarlar',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 16),
          if (user != null)
            Material(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(18),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => Navigator.of(context).pushNamed('/profil'),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      Avatar(user.initials),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              user.fullName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              user.email,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppColors.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.chevron_right_rounded,
                        color: AppColors.muted,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          _Group('Tercihler', [
            const _ValueRow('Ana para birimi', 'Türk Lirası (₺)'),
            const _ValueRow('Değer hesabı', 'Alış fiyatı'),
            _SwitchRow(
              id: 'birlestir',
              label: 'Aynı türleri birleştir',
              value: settings.mergeSameKind,
              onChanged: settings.setMergeSameKind,
            ),
            _SwitchRow(
              id: 'bildirim',
              label: 'Fiyat bildirimleri',
              value: settings.priceAlerts,
              onChanged: settings.setPriceAlerts,
            ),
            if (settings.priceAlerts)
              _ThresholdRow(
                value: settings.alertThreshold,
                onChanged: settings.setAlertThreshold,
              ),
            const _ValueRow('Görünüm', 'Sistem', muted: true),
          ]),
          _Group('Güvenlik', [
            _SwitchRow(
              id: 'kilit',
              label: 'Parmak izi / Face ID ile aç',
              value: _lock,
              onChanged: (v) => setState(() => _lock = v),
            ),
            _SwitchRow(
              id: 'gizle',
              label: 'Bakiyeyi gizle',
              value: settings.hideBalance,
              onChanged: settings.setHideBalance,
            ),
          ]),
          _Group('Hakkında', [
            _ValueRow('Fiyat kaynağı', source),
            const _ValueRow('Sürüm', '0.1.0'),
            _LinkRow(
              id: 'gizlilik',
              label: 'Gizlilik politikası',
              onTap: _openPrivacyPolicy,
            ),
          ]),
        ],
      ),
    );
  }
}

class _Group extends StatelessWidget {
  const _Group(this.title, this.rows);

  final String title;
  final List<Widget> rows;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 22, 0, 8),
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.muted,
            ),
          ),
        ),
        Material(
          color: AppColors.card,
          clipBehavior: Clip.antiAlias,
          borderRadius: BorderRadius.circular(16),
          child: Column(
            children: [
              for (var i = 0; i < rows.length; i++) ...[
                if (i > 0) const Divider(height: 1, color: Color(0xFFE8ECE9)),
                rows[i],
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _ValueRow extends StatelessWidget {
  const _ValueRow(this.label, this.value, {this.muted = false});

  final String label;
  final String value;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 50),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w500,
                color: muted ? AppColors.muted : AppColors.ink,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.right,
              style: const TextStyle(fontSize: 14, color: AppColors.muted),
            ),
          ),
        ],
      ),
    );
  }
}

/// Dokununca uygulama dışında bir sayfa açan satır.
class _LinkRow extends StatelessWidget {
  const _LinkRow({required this.id, required this.label, required this.onTap});

  final String id;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      key: Key(id),
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 50),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            const Icon(Icons.open_in_new_rounded, color: AppColors.muted),
          ],
        ),
      ),
    );
  }
}

/// Hangi büyüklükte günlük değişimin bildirileceği.
class _ThresholdRow extends StatelessWidget {
  const _ThresholdRow({required this.value, required this.onChanged});

  final double value;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Değişim eşiği',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 4),
          const Text(
            'Elindeki bir varlık gün içinde bu kadar yükselir ya da düşerse '
            'haber verilir. Yalnızca uygulama açıkken çalışır.',
            style: TextStyle(fontSize: 13, color: AppColors.muted),
          ),
          const SizedBox(height: 8),
          Wrap(
            // Beş seçenek dar telefonda da tek satıra sığsın.
            spacing: 6,
            runSpacing: 4,
            children: [
              for (final t in alertThresholds)
                ChoiceChip(
                  key: Key('esik-${_label(t)}'),
                  label: Text('%${_label(t).replaceAll('.', ',')}'),
                  selected: t == value,
                  showCheckmark: false,
                  labelPadding: const EdgeInsets.symmetric(horizontal: 2),
                  selectedColor: AppColors.green,
                  labelStyle: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: t == value ? Colors.white : AppColors.ink,
                  ),
                  onSelected: (_) => onChanged(t),
                ),
            ],
          ),
        ],
      ),
    );
  }

  /// `2.0` -> `2`, `0.5` -> `0.5`
  static String _label(double t) =>
      t == t.roundToDouble() ? '${t.round()}' : '$t';
}

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    required this.id,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String id;
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return SwitchListTile(
      key: Key(id),
      value: value,
      onChanged: onChanged,
      activeTrackColor: AppColors.green,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16),
      title: Text(
        label,
        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
      ),
    );
  }
}
