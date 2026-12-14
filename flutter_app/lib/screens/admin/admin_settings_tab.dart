import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../config/app_theme.dart';
import '../../l10n/app_localizations.dart';
import '../../models/models.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_service.dart';
import '../../widgets/ssf_chrome.dart';

class AdminSettingsTab extends StatefulWidget {
  const AdminSettingsTab({super.key});

  @override
  State<AdminSettingsTab> createState() => _AdminSettingsTabState();
}

class _AdminSettingsTabState extends State<AdminSettingsTab> {
  final _appNameCtrl = TextEditingController();
  final _currencyCtrl = TextEditingController();
  Map<String, dynamic> _stats = {};
  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _appNameCtrl.dispose();
    _currencyCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final res = await context.read<ApiService>().get('/api/admin/stats');
      final settings =
          AppSettings.fromJson(res['settings'] as Map<String, dynamic>?);
      _appNameCtrl.text = settings.appName;
      _currencyCtrl.text = settings.currency;
      setState(() {
        _stats = (res['stats'] as Map<String, dynamic>?) ?? {};
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString()), backgroundColor: AppTheme.danger),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _save() async {
    final s = context.trRead;
    setState(() => _saving = true);
    try {
      final res = await context.read<ApiService>().put('/api/admin/settings', {
        'appName': _appNameCtrl.text.trim(),
        'currency': _currencyCtrl.text.trim(),
      });
      final updated =
          AppSettings.fromJson(res['settings'] as Map<String, dynamic>?);
      if (!mounted) return;
      context.read<AuthProvider>().updateSettings(updated);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(s.settingsSaved),
          backgroundColor: AppTheme.success,
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString()), backgroundColor: AppTheme.danger),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.tr;
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          s.systemOverview,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppTheme.primary,
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            _StatCard(s.navDepartments, '${_stats['departments'] ?? 0}', Icons.apartment_rounded),
            _StatCard(s.navUsers, '${_stats['users'] ?? 0}', Icons.people_rounded),
            _StatCard(s.navShops, '${_stats['shops'] ?? 0}', Icons.storefront_rounded),
            _StatCard(s.statMeals, '${_stats['items'] ?? 0}', Icons.fastfood_rounded),
            _StatCard(s.statRounds, '${_stats['rounds'] ?? 0}', Icons.schedule_rounded),
            _StatCard(s.navOrdersDdu, '${_stats['orders'] ?? 0}', Icons.receipt_long_rounded),
          ],
        ),
        const SizedBox(height: 24),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.appSettings,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.primary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _appNameCtrl,
                    decoration: InputDecoration(
                      labelText: s.appNameField,
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _currencyCtrl,
                    decoration: InputDecoration(
                      labelText: s.currencyField,
                      hintText: 'ل.س / ر.س / ج.م / \$',
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      for (final sym in const [
                        'ل.س ',
                        'ر.س ',
                        'ج.م ',
                        'د.إ ',
                        '\$',
                        '€',
                      ])
                        ActionChip(
                          label: Text(sym.trim()),
                          onPressed: () =>
                              setState(() => _currencyCtrl.text = sym),
                        ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  SsfGoldButton(
                    onPressed: _saving ? null : _save,
                    height: 46,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.save_rounded, size: 19),
                        const SizedBox(width: 8),
                        Text(_saving ? s.saving : s.saveSettings),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _StatCard(this.label, this.value, this.icon);

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 162,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: AppTheme.mintLight,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: AppTheme.primary, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      value,
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.primary,
                      ),
                    ),
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
