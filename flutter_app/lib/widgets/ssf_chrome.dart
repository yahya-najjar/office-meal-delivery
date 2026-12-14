import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../config/app_theme.dart';
import '../l10n/app_localizations.dart';
import '../providers/locale_provider.dart';

/// Geometric Islamic gold ornament overlay matching docs/design.md Section 1:
/// repeated at low opacity (0.06) and faded smoothly toward left/right edges.
class SsfOrnamentOverlay extends StatelessWidget {
  final double opacity;

  const SsfOrnamentOverlay({super.key, this.opacity = 0.065});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: ShaderMask(
        blendMode: BlendMode.dstIn,
        shaderCallback: (bounds) => const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          stops: [0.0, 0.18, 0.82, 1.0],
          colors: [
            Colors.transparent,
            Colors.black,
            Colors.black,
            Colors.transparent,
          ],
        ).createShader(bounds),
        child: Opacity(
          opacity: opacity,
          child: const DecoratedBox(
            decoration: BoxDecoration(
              image: DecorationImage(
                image: AssetImage('assets/images/ornament-pattern.png'),
                repeat: ImageRepeat.repeat,
                scale: 1.8,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Signature 1px gold gradient seam (`transparent -> gold -> transparent`).
class SsfGoldSeam extends StatelessWidget {
  final double verticalMargin;

  const SsfGoldSeam({super.key, this.verticalMargin = 0});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 1,
      margin: EdgeInsets.symmetric(vertical: verticalMargin),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.transparent,
            AppTheme.gold,
            AppTheme.goldPale,
            AppTheme.gold,
            Colors.transparent,
          ],
        ),
      ),
    );
  }
}

/// Shows a consistent floating toast that always includes a close (X) icon and
/// always auto-dismisses after [duration], even when an [action] is provided
/// (Flutter 3.50 defaults `persist` to `action != null`, which previously kept
/// action snackbars stuck on screen indefinitely).
void showAppToast(
  BuildContext context,
  String message, {
  Color backgroundColor = AppTheme.primary,
  SnackBarAction? action,
  Duration? duration,
}) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;
  final effectiveDuration = duration ??
      (action != null
          ? const Duration(seconds: 6)
          : const Duration(seconds: 4));
  final screenWidth = MediaQuery.maybeOf(context)?.size.width ?? 0;
  final toastWidth = screenWidth >= 720 ? 520.0 : null;

  messenger.clearSnackBars();
  messenger.showSnackBar(
    SnackBar(
      content: Text(
        message,
        style: const TextStyle(
          fontFamily: AppTheme.fontFamily,
          color: Colors.white,
          fontWeight: FontWeight.w600,
        ),
      ),
      backgroundColor: backgroundColor,
      behavior: SnackBarBehavior.floating,
      width: toastWidth,
      showCloseIcon: true,
      closeIconColor: Colors.white,
      duration: effectiveDuration,
      persist: false,
      dismissDirection: DismissDirection.horizontal,
      action: action,
    ),
  );
}

/// Royal Gold CTA button matching `.ssf-btn-gold` (gold gradient + dark emerald ink).
class SsfGoldButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final Widget child;
  final double height;
  final EdgeInsetsGeometry padding;
  final bool fullWidth;

  const SsfGoldButton({
    super.key,
    required this.onPressed,
    required this.child,
    this.height = 48,
    this.padding = const EdgeInsets.symmetric(horizontal: 20),
    this.fullWidth = false,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final styledChild = DefaultTextStyle.merge(
      style: const TextStyle(
        fontFamily: AppTheme.fontFamily,
        color: AppTheme.primaryDark,
        fontWeight: FontWeight.w700,
        fontSize: 15,
      ),
      child: IconTheme.merge(
        data: const IconThemeData(color: AppTheme.primaryDark, size: 20),
        child: child,
      ),
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: enabled ? AppTheme.goldGradient : null,
        color: enabled ? null : AppTheme.gold.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(12),
        boxShadow: enabled
            ? const [
                BoxShadow(
                  color: Color(0x40B09060),
                  blurRadius: 14,
                  offset: Offset(0, 4),
                ),
              ]
            : null,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            width: fullWidth ? double.infinity : null,
            height: height,
            padding: padding,
            alignment: fullWidth ? Alignment.center : null,
            child: fullWidth
                ? styledChild
                : Center(widthFactor: 1, child: styledChild),
          ),
        ),
      ),
    );
  }
}

/// Language toggle pill matching `.lang-toggle` (globe icon + border + light text).
class SsfLanguageToggle extends StatelessWidget {
  final bool darkBackground;

  const SsfLanguageToggle({super.key, this.darkBackground = true});

  @override
  Widget build(BuildContext context) {
    final locale = context.watch<LocaleProvider>();
    final label = locale.isArabic ? 'EN' : 'العربية';
    final fg = darkBackground ? AppTheme.headerText : AppTheme.primary;
    final borderColor = darkBackground
        ? AppTheme.headerText.withValues(alpha: 0.32)
        : AppTheme.borderStrong;
    final bgColor = darkBackground
        ? Colors.white.withValues(alpha: 0.08)
        : Colors.white;

    return Tooltip(
      message: locale.isArabic ? 'Switch to English' : 'التبديل إلى العربية',
      child: InkWell(
        onTap: () => context.read<LocaleProvider>().toggleLanguage(),
        borderRadius: BorderRadius.circular(999),
        child: Container(
          height: 36,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: borderColor),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.language_rounded, size: 17, color: AppTheme.gold400),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  color: fg,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Translucent icon button for the dark sovereign topbar (`.topbar-icon-btn`).
class SsfTopbarIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  final int badgeCount;

  const SsfTopbarIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.badgeCount = 0,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
          ),
          child: Center(
            child: Badge(
              isLabelVisible: badgeCount > 0,
              backgroundColor: AppTheme.danger,
              label: Text('$badgeCount'),
              child: Icon(icon, size: 20, color: AppTheme.headerText),
            ),
          ),
        ),
      ),
    );
  }
}

/// Dark sovereign emerald top bar matching `.admin-topbar` in theme-v2.css.
class SsfTopBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final String? subtitle;
  final IconData leadingIcon;
  final List<Widget> actions;
  final Widget? liveDot;

  const SsfTopBar({
    super.key,
    required this.title,
    this.subtitle,
    required this.leadingIcon,
    this.actions = const [],
    this.liveDot,
  });

  @override
  Size get preferredSize => const Size.fromHeight(64);

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: AppTheme.topbarGradient,
        border: Border(
          bottom: BorderSide(color: Color(0x33C8B489), width: 1),
        ),
        boxShadow: [
          BoxShadow(
            color: Color(0x14052523),
            blurRadius: 12,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: AppTheme.goldAvatarGradient,
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.gold500.withValues(alpha: 0.35),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Icon(leadingIcon, color: AppTheme.primaryDark, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: AppTheme.fontFamily,
                        color: Colors.white,
                        fontSize: 16.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (subtitle != null || liveDot != null)
                      Row(
                        children: [
                          if (liveDot != null) ...[
                            liveDot!,
                            const SizedBox(width: 6),
                          ],
                          if (subtitle != null)
                            Flexible(
                              child: Text(
                                subtitle!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontFamily: AppTheme.fontFamily,
                                  color: AppTheme.headerText.withValues(alpha: 0.72),
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                        ],
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              ...actions.map((w) => Padding(
                    padding: const EdgeInsetsDirectional.only(start: 6),
                    child: w,
                  )),
            ],
          ),
        ),
      ),
    );
  }
}

class SsfSidebarItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final int badgeCount;

  const SsfSidebarItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    this.badgeCount = 0,
  });
}

/// Deep sovereign emerald sidebar matching `.admin-sidebar` in theme-v2.css.
class SsfSidebar extends StatelessWidget {
  final String brandTitle;
  final String brandSubtitle;
  final IconData brandIcon;
  final String groupLabel;
  final List<SsfSidebarItem> items;
  final int selectedIndex;
  final ValueChanged<int> onSelect;
  final VoidCallback onLogout;

  const SsfSidebar({
    super.key,
    required this.brandTitle,
    required this.brandSubtitle,
    required this.brandIcon,
    required this.groupLabel,
    required this.items,
    required this.selectedIndex,
    required this.onSelect,
    required this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    final s = context.tr;
    return Container(
      width: 256,
      decoration: const BoxDecoration(
        gradient: AppTheme.sidebarGradient,
        border: BorderDirectional(
          end: BorderSide(color: Color(0x1FFFFFFF), width: 1),
        ),
      ),
      child: Stack(
        children: [
          const Positioned.fill(child: SsfOrnamentOverlay(opacity: 0.035)),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Brand header
              Container(
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
                decoration: const BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: Color(0x14FFFFFF)),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white,
                        border: Border.all(
                          color: AppTheme.gold400.withValues(alpha: 0.7),
                          width: 1.5,
                        ),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x52000000),
                            blurRadius: 14,
                            offset: Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Icon(brandIcon, color: AppTheme.primary, size: 22),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            brandTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                            ),
                          ),
                          Text(
                            brandSubtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: AppTheme.goldPale.withValues(alpha: 0.78),
                              fontSize: 11.5,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Section label
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 18, 18, 8),
                child: Text(
                  groupLabel,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.45),
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                  ),
                ),
              ),

              // Nav items
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  itemCount: items.length,
                  itemBuilder: (context, index) {
                    final item = items[index];
                    final active = index == selectedIndex;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: InkWell(
                        onTap: () => onSelect(index),
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 11,
                          ),
                          decoration: BoxDecoration(
                            color: active
                                ? const Color(0x24C8B489)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(10),
                            border: active
                                ? Border.all(color: const Color(0x38C8B489))
                                : null,
                          ),
                          child: Row(
                            children: [
                              if (active)
                                Container(
                                  width: 3,
                                  height: 20,
                                  margin: const EdgeInsetsDirectional.only(end: 10),
                                  decoration: BoxDecoration(
                                    gradient: AppTheme.goldAvatarGradient,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                ),
                              Badge(
                                isLabelVisible: item.badgeCount > 0,
                                backgroundColor: AppTheme.danger,
                                label: Text('${item.badgeCount}'),
                                child: Icon(
                                  active ? item.activeIcon : item.icon,
                                  size: 20,
                                  color: active
                                      ? AppTheme.gold400
                                      : Colors.white.withValues(alpha: 0.78),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  item.label,
                                  style: TextStyle(
                                    color: active
                                        ? Colors.white
                                        : Colors.white.withValues(alpha: 0.78),
                                    fontSize: 14,
                                    fontWeight: active
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),

              // Logout footer
              Container(
                padding: const EdgeInsets.fromLTRB(10, 10, 10, 14),
                decoration: const BoxDecoration(
                  border: Border(
                    top: BorderSide(color: Color(0x14FFFFFF)),
                  ),
                ),
                child: InkWell(
                  onTap: onLogout,
                  borderRadius: BorderRadius.circular(10),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.logout_rounded,
                          size: 19,
                          color: Colors.red.shade200,
                        ),
                        const SizedBox(width: 10),
                        Text(
                          s.signOut,
                          style: TextStyle(
                            color: Colors.red.shade100,
                            fontWeight: FontWeight.w600,
                            fontSize: 13.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
