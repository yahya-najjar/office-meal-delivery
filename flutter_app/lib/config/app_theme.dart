import 'package:material_ui/material_ui.dart';
import '../widgets/shop_icon_widget.dart';

/// Exact SSF Sovereign Emerald & Royal Gold design system
/// ported from the Holding Complaints portal (docs/design.md & theme-v2.css).
class AppTheme {
  static const String fontFamily = 'ITF Qomra';

  // Sovereign Emerald palette
  static const Color primary = Color(0xFF064239); // --ssf-primary
  static const Color primaryDark = Color(0xFF002623); // --header-green
  static const Color primaryLight = Color(0xFF16685C); // --ssf-primary-light
  static const Color g900 = Color(0xFF052523);
  static const Color g800 = Color(0xFF062C2A);
  static const Color g700 = Color(0xFF0A3C38);
  static const Color g600 = Color(0xFF0F4E48);
  static const Color heroDarkStart = Color(0xFF031B17);
  static const Color heroDarkEnd = Color(0xFF0F5246);
  static const Color sidebarBottom = Color(0xFF03201D);

  // Mint accents
  static const Color mintLight = Color(0xFFD9EEE9); // --ssf-alt-light
  static const Color mintSoft = Color(0xFFEAF4F3); // --g-50
  static const Color mintDark = Color(0xFFA9CCC4); // --ssf-alt-dark

  // Royal Gold palette
  static const Color gold = Color(0xFFB9A87B); // --ssf-secondary
  static const Color goldActive = Color(0xFFB7A678); // --gold-active
  static const Color goldHover = Color(0xFFC9B98C); // --gold-hover
  static const Color goldLight = Color(0xFFCDBF95);
  static const Color goldPale = Color(0xFFE8D9B0);
  static const Color goldDark = Color(0xFF94855B); // --ssf-secondary-dark
  static const Color gold400 = Color(0xFFC8B489);
  static const Color gold500 = Color(0xFFB09060);
  static const Color goldSoft = Color(0xFFF6F1E4);

  // Surfaces & borders
  static const Color surfaceBg = Color(0xFFF9F9F7); // --ssf-bg
  static const Color surfaceAlt = Color(0xFFF3F3F1); // --body-bg
  static const Color surface2 = Color(0xFFF7FAF9); // --ad-surface-2
  static const Color cardBg = Color(0xFFFFFFFF);
  static const Color border = Color(0xFFDFE7E4); // --ad-border
  static const Color borderStrong = Color(0xFFC7D4D0);
  static const Color divider = Color(0xFFECF1EF);

  // Typography colors
  static const Color textPrimary = Color(0xFF0E1F1D); // --ad-text
  static const Color textSecondary = Color(0xFF4A5E58); // --ad-text-mid
  static const Color textDim = Color(0xFF8A9E98); // --ad-text-dim
  static const Color headerText = Color(0xFFEEEADF); // --header-text
  static const Color textOnDark = Color(0xFFF1F5F6); // --ssf-text-light

  // Semantic state colors (from theme-v2.css)
  static const Color success = Color(0xFF1F8F5F);
  static const Color successBg = Color(0xFFE3F4EC);
  static const Color warning = Color(0xFFD49228);
  static const Color warningBg = Color(0xFFFCF2E1);
  static const Color danger = Color(0xFFC0392B);
  static const Color dangerBg = Color(0xFFFBE9E7);
  static const Color info = Color(0xFF1A7587);
  static const Color infoBg = Color(0xFFE4F2F5);

  // Backwards-compatible aliases
  static const Color primarySoft = mintSoft;
  static const Color dduAccent = primary;
  static const Color dduBg = mintLight;
  static const Color adminAccent = g700;
  static const Color adminBg = goldSoft;

  // Gradients
  static const LinearGradient heroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [heroDarkStart, heroDarkEnd],
  );

  static const LinearGradient topbarGradient = LinearGradient(
    begin: Alignment.centerRight,
    end: Alignment.centerLeft,
    colors: [g900, g700],
  );

  static const LinearGradient sidebarGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [g900, sidebarBottom],
  );

  static const LinearGradient goldGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [gold, goldLight],
  );

  static const LinearGradient goldAvatarGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [gold400, gold500],
  );

  static List<BoxShadow> get cardShadow => const [
        BoxShadow(
          color: Color(0x12052523),
          blurRadius: 16,
          offset: Offset(0, 4),
        ),
        BoxShadow(
          color: Color(0x0A052523),
          blurRadius: 4,
          offset: Offset(0, 1),
        ),
      ];

  static ThemeData buildTheme() {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: primary,
      brightness: Brightness.light,
      primary: primary,
      secondary: gold,
      surface: surfaceBg,
      error: danger,
    );

    final baseText = Typography.blackMountainView.apply(
      fontFamily: fontFamily,
      bodyColor: textPrimary,
      displayColor: primary,
    );

    return ThemeData(
      useMaterial3: true,
      fontFamily: fontFamily,
      textTheme: baseText,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: surfaceBg,
      appBarTheme: const AppBarTheme(
        backgroundColor: g900,
        foregroundColor: headerText,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        iconTheme: IconThemeData(color: headerText),
        titleTextStyle: TextStyle(
          fontFamily: fontFamily,
          color: headerText,
          fontSize: 18,
          fontWeight: FontWeight.w700,
        ),
      ),
      cardTheme: CardThemeData(
        color: cardBg,
        elevation: 0,
        margin: EdgeInsets.zero,
        shadowColor: const Color(0x1A052523),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: border, width: 1),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        labelStyle: const TextStyle(
          fontFamily: fontFamily,
          color: textSecondary,
          fontWeight: FontWeight.w500,
        ),
        hintStyle: const TextStyle(
          fontFamily: fontFamily,
          color: textDim,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: primary, width: 1.6),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontSize: 14.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primary,
          side: const BorderSide(color: borderStrong),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: primaryLight,
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: Colors.white,
        indicatorColor: mintLight,
        elevation: 4,
        surfaceTintColor: Colors.transparent,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontFamily: fontFamily,
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? primary : textSecondary,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? primary : textSecondary,
          );
        }),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: mintSoft,
        selectedColor: primary,
        disabledColor: surfaceAlt,
        checkmarkColor: goldPale,
        surfaceTintColor: Colors.transparent,
        labelStyle: const TextStyle(
          fontFamily: fontFamily,
          fontWeight: FontWeight.w700,
          fontSize: 13,
          color: primary,
        ),
        secondaryLabelStyle: const TextStyle(
          fontFamily: fontFamily,
          fontWeight: FontWeight.w700,
          fontSize: 13,
          color: Colors.white,
        ),
        side: WidgetStateBorderSide.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const BorderSide(color: primary, width: 1.2);
          }
          return const BorderSide(color: borderStrong, width: 1.1);
        }),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          textStyle: WidgetStateProperty.all(
            const TextStyle(
              fontFamily: fontFamily,
              fontWeight: FontWeight.w700,
              fontSize: 13,
            ),
          ),
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) return primary;
            return Colors.white;
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) return Colors.white;
            return primary;
          }),
          side: WidgetStateProperty.all(const BorderSide(color: borderStrong)),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: divider,
        thickness: 1,
        space: 1,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        showCloseIcon: true,
        closeIconColor: Colors.white,
        actionTextColor: goldPale,
        backgroundColor: g900,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        contentTextStyle: const TextStyle(
          fontFamily: fontFamily,
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
      ),
    );
  }

  static Widget buildShopIcon(
    String iconKey, {
    required Color color,
    double size = 24,
  }) {
    if (iconKey == 'falafel_wrap') {
      return FalafelWrapIcon(color: color, size: size);
    }
    return Icon(shopIcon(iconKey), color: color, size: size);
  }

  static IconData shopIcon(String iconKey) {
    switch (iconKey) {
      case 'bakery_dining':
        return Icons.bakery_dining_rounded;
      case 'lunch_dining':
        return Icons.lunch_dining_rounded;
      case 'local_cafe':
        return Icons.local_cafe_rounded;
      case 'local_pizza':
        return Icons.local_pizza_rounded;
      case 'ramen_dining':
        return Icons.ramen_dining_rounded;
      case 'icecream':
        return Icons.icecream_rounded;
      case 'fastfood':
        return Icons.fastfood_rounded;
      case 'soup_kitchen':
        return Icons.soup_kitchen_rounded;
      default:
        return Icons.restaurant_rounded;
    }
  }
}
