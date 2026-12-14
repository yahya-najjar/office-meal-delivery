import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../config/app_theme.dart';
import '../l10n/app_localizations.dart';
import '../providers/auth_provider.dart';
import '../widgets/ssf_chrome.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _usernameCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  bool _obscurePassword = true;
  bool _showDemoAccounts = false;

  @override
  void dispose() {
    _usernameCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final auth = context.read<AuthProvider>();
    await auth.login(
      username: _usernameCtrl.text,
      password: _passwordCtrl.text,
    );
  }

  void _fillDemo(String username, String password) {
    _usernameCtrl.text = username;
    _passwordCtrl.text = password;
    setState(() {});
  }

  Future<void> _openServerUrlDialog() async {
    final auth = context.read<AuthProvider>();
    final s = context.trRead;
    final ctrl = TextEditingController(text: auth.serverUrl);
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.serverUrlTitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              s.serverUrlDesc,
              style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: ctrl,
              textDirection: TextDirection.ltr,
              decoration: InputDecoration(
                labelText: s.serverUrl,
                hintText: 'http://localhost:3000',
              ),
              keyboardType: TextInputType.url,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(s.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            child: Text(s.save),
          ),
        ],
      ),
    );

    if (result != null && result.isNotEmpty) {
      await auth.updateServerUrl(result);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final s = context.tr;
    final isWide = MediaQuery.of(context).size.width >= 940;
    final portalTitle =
        (auth.settings.appName == 'Office Meal Delivery' && s.isAr)
            ? s.defaultPortalName
            : auth.settings.appName;

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: AppTheme.heroGradient),
        child: Stack(
          children: [
            // Soft golden radial glow behind the vault card
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: s.isAr
                          ? const Alignment(-0.55, -0.1)
                          : const Alignment(0.55, -0.1),
                      radius: 0.9,
                      colors: [
                        AppTheme.gold.withValues(alpha: 0.16),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // Authentic SSF Islamic geometric ornament pattern (masked horizontally)
            const Positioned.fill(child: SsfOrnamentOverlay(opacity: 0.065)),

            SafeArea(
              child: Column(
                children: [
                  // Floating top header bar (matching .site-header)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 14,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: AppTheme.goldAvatarGradient,
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x45000000),
                                blurRadius: 12,
                                offset: Offset(0, 4),
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.restaurant_menu_rounded,
                            color: AppTheme.primaryDark,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                portalTitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: AppTheme.headerText,
                                  fontSize: 16.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                s.portalEyebrow,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: AppTheme.gold400,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SsfLanguageToggle(darkBackground: true),
                        const SizedBox(width: 8),
                        SsfTopbarIconButton(
                          icon: Icons.dns_outlined,
                          tooltip: s.serverUrl,
                          onPressed: _openServerUrlDialog,
                        ),
                      ],
                    ),
                  ),

                  const SsfGoldSeam(),

                  // Main vault body
                  Expanded(
                    child: Center(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 28,
                        ),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: isWide ? 1040 : 450,
                          ),
                          child: isWide
                              ? Row(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    Expanded(
                                      child: _BrandCopyColumn(
                                        portalTitle: portalTitle,
                                      ),
                                    ),
                                    const SizedBox(width: 48),
                                    SizedBox(
                                      width: 440,
                                      child: _buildVaultCard(
                                        context,
                                        auth,
                                        s,
                                        portalTitle,
                                      ),
                                    ),
                                  ],
                                )
                              : _buildVaultCard(context, auth, s, portalTitle),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildVaultCard(
    BuildContext context,
    AuthProvider auth,
    AppStrings s,
    String portalTitle,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.97),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppTheme.gold.withValues(alpha: 0.42),
          width: 1.2,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x4D02120F),
            blurRadius: 34,
            offset: Offset(0, 16),
          ),
          BoxShadow(
            color: Color(0x28F1DA9B),
            blurRadius: 24,
            spreadRadius: -4,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Vault top header with floating emblem & gold seam
          Container(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 18),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [AppTheme.g900, AppTheme.primary],
              ),
              borderRadius: BorderRadius.vertical(top: Radius.circular(18.8)),
            ),
            child: Column(
              children: [
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: AppTheme.goldGradient,
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.gold.withValues(alpha: 0.45),
                        blurRadius: 18,
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.lock_person_rounded,
                    color: AppTheme.primaryDark,
                    size: 28,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  s.signInTitle,
                  style: const TextStyle(
                    color: AppTheme.headerText,
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  s.signInSubtitle,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppTheme.textOnDark.withValues(alpha: 0.78),
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),

          const SsfGoldSeam(),

          // Form body
          Padding(
            padding: const EdgeInsets.all(24),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    controller: _usernameCtrl,
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.username],
                    decoration: InputDecoration(
                      labelText: s.username,
                      hintText: s.usernameHint,
                      prefixIcon: const Icon(
                        Icons.person_outline_rounded,
                        color: AppTheme.primaryLight,
                      ),
                    ),
                    validator: (val) => (val == null || val.trim().isEmpty)
                        ? s.enterUsername
                        : null,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _passwordCtrl,
                    obscureText: _obscurePassword,
                    textInputAction: TextInputAction.done,
                    autofillHints: const [AutofillHints.password],
                    onFieldSubmitted: (_) => _submit(),
                    decoration: InputDecoration(
                      labelText: s.password,
                      prefixIcon: const Icon(
                        Icons.lock_outline_rounded,
                        color: AppTheme.primaryLight,
                      ),
                      suffixIcon: IconButton(
                        onPressed: () => setState(
                          () => _obscurePassword = !_obscurePassword,
                        ),
                        icon: Icon(
                          _obscurePassword
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ),
                    validator: (val) =>
                        (val == null || val.isEmpty) ? s.enterPassword : null,
                  ),
                  if (auth.error != null) ...[
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppTheme.dangerBg,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: AppTheme.danger.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.error_outline_rounded,
                            color: AppTheme.danger,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              auth.error!,
                              style: const TextStyle(
                                color: AppTheme.danger,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 22),
                  SsfGoldButton(
                    onPressed: auth.isLoading ? null : _submit,
                    height: 50,
                    child: auth.isLoading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: AppTheme.primaryDark,
                            ),
                          )
                        : Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.login_rounded, size: 20),
                              const SizedBox(width: 8),
                              Text(s.signIn),
                            ],
                          ),
                  ),
                  const SizedBox(height: 14),

                  // Demo accounts & Server URL strip
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      TextButton.icon(
                        onPressed: () => setState(
                          () => _showDemoAccounts = !_showDemoAccounts,
                        ),
                        icon: Icon(
                          _showDemoAccounts
                              ? Icons.expand_less_rounded
                              : Icons.key_rounded,
                          size: 18,
                        ),
                        label: Text(s.demoAccounts),
                      ),
                      TextButton.icon(
                        onPressed: _openServerUrlDialog,
                        icon: const Icon(Icons.dns_outlined, size: 17),
                        label: Text(s.serverUrl),
                      ),
                    ],
                  ),

                  if (_showDemoAccounts)
                    Container(
                      margin: const EdgeInsets.only(top: 6),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppTheme.surface2,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppTheme.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.tapToFillDemo,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              ActionChip(
                                avatar: const Icon(Icons.person_rounded, size: 16),
                                label: Text('${s.roleEmployee} (ahmed)'),
                                onPressed: () => _fillDemo('ahmed', '123456'),
                              ),
                              ActionChip(
                                avatar: const Icon(Icons.person_rounded, size: 16),
                                label: Text('${s.roleEmployee} (sara)'),
                                onPressed: () => _fillDemo('sara', '123456'),
                              ),
                              ActionChip(
                                avatar: const Icon(
                                  Icons.delivery_dining_rounded,
                                  size: 16,
                                ),
                                label: Text('${s.roleDdu} (delivery)'),
                                onPressed: () =>
                                    _fillDemo('delivery', 'delivery123'),
                              ),
                              ActionChip(
                                avatar: const Icon(
                                  Icons.admin_panel_settings_rounded,
                                  size: 16,
                                ),
                                label: Text('${s.roleAdmin} (admin)'),
                                onPressed: () => _fillDemo('admin', 'admin123'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                  const SizedBox(height: 8),
                  Text(
                    '${s.serverLabel} ${auth.serverUrl}',
                    textAlign: TextAlign.center,
                    textDirection: TextDirection.ltr,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppTheme.textDim,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BrandCopyColumn extends StatelessWidget {
  final String portalTitle;

  const _BrandCopyColumn({required this.portalTitle});

  @override
  Widget build(BuildContext context) {
    final s = context.tr;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: AppTheme.gold.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: AppTheme.gold.withValues(alpha: 0.4)),
          ),
          child: Text(
            s.portalEyebrow,
            style: const TextStyle(
              color: AppTheme.goldPale,
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(height: 18),
        Text(
          s.loginHeroTitle,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 38,
            fontWeight: FontWeight.w700,
            height: 1.25,
          ),
        ),
        const SizedBox(height: 14),
        Text(
          s.loginHeroDesc,
          style: TextStyle(
            color: AppTheme.textOnDark.withValues(alpha: 0.84),
            fontSize: 15.5,
            height: 1.65,
          ),
        ),
        const SizedBox(height: 28),
        _FeatureRow(Icons.shopping_bag_rounded, s.loginFeature1),
        const SizedBox(height: 14),
        _FeatureRow(Icons.notifications_active_rounded, s.loginFeature2),
        const SizedBox(height: 14),
        _FeatureRow(Icons.verified_user_rounded, s.loginFeature3),
      ],
    );
  }
}

class _FeatureRow extends StatelessWidget {
  final IconData icon;
  final String text;

  const _FeatureRow(this.icon, this.text);

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: AppTheme.gold.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppTheme.gold.withValues(alpha: 0.35)),
          ),
          child: Icon(icon, color: AppTheme.goldPale, size: 19),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              color: AppTheme.headerText,
              fontSize: 14.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
