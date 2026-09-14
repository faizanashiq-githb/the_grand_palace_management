import 'package:flutter/material.dart';

/// ============================================================
/// THE GRAND PALACE
/// GLOBAL ANALYTICAL DESIGN SYSTEM
/// ============================================================
///
/// IMPORTANT:
/// Every screen in the application should use this theme.
/// Do not create a separate color/theme system inside individual
/// screens unless a special chart/visualization requires it.
/// ============================================================

class GrandPalaceTheme {
  GrandPalaceTheme._();

  // ============================================================
  // BRAND COLORS
  // ============================================================

  static const Color primary = Color(0xff3157D5);
  static const Color primaryDark = Color(0xff203B9B);
  static const Color primaryLight = Color(0xffEAF0FF);

  static const Color background = Color(0xffF4F7FB);
  static const Color surface = Colors.white;
  static const Color surfaceSoft = Color(0xffF8FAFD);

  static const Color textPrimary = Color(0xff172033);
  static const Color textSecondary = Color(0xff667085);
  static const Color textMuted = Color(0xff98A2B3);

  static const Color border = Color(0xffE4E8F0);

  static const Color success = Color(0xff16A34A);
  static const Color warning = Color(0xffF59E0B);
  static const Color danger = Color(0xffDC2626);
  static const Color info = Color(0xff2563EB);

  // Analytical colors
  static const Color revenue = Color(0xff3157D5);
  static const Color advance = Color(0xff16A34A);
  static const Color balance = Color(0xffF59E0B);
  static const Color security = Color(0xff7C3AED);
  static const Color damage = Color(0xffDC2626);

  // ============================================================
  // RADIUS
  // ============================================================

  static const double radiusSmall = 10;
  static const double radiusMedium = 14;
  static const double radiusLarge = 18;
  static const double radiusXLarge = 22;

  // ============================================================
  // SPACING
  // ============================================================

  static const double pagePadding = 18;
  static const double sectionGap = 22;
  static const double cardGap = 12;

  // ============================================================
  // LIGHT THEME
  // ============================================================

  static ThemeData light() {
    final colorScheme =
        ColorScheme.fromSeed(
          seedColor: primary,
          brightness: Brightness.light,
        ).copyWith(
          primary: primary,
          onPrimary: Colors.white,
          secondary: info,
          surface: surface,
          onSurface: textPrimary,
          error: danger,
          onError: Colors.white,
        );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: colorScheme,

      scaffoldBackgroundColor: background,

      fontFamily: 'Roboto',

      visualDensity: VisualDensity.adaptivePlatformDensity,

      // ========================================================
      // APP BAR
      // ========================================================
      appBarTheme: const AppBarTheme(
        backgroundColor: background,
        foregroundColor: textPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: textPrimary,
          fontSize: 21,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.3,
        ),
      ),

      // ========================================================
      // CARD
      // ========================================================
      cardTheme: CardThemeData(
        color: surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusLarge),
          side: const BorderSide(color: border, width: 0.8),
        ),
      ),

      // ========================================================
      // INPUT FIELDS
      // ========================================================
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,

        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),

        labelStyle: const TextStyle(
          color: textSecondary,
          fontWeight: FontWeight.w500,
        ),

        hintStyle: const TextStyle(color: textMuted),

        prefixIconColor: textSecondary,

        suffixIconColor: textSecondary,

        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMedium),
          borderSide: const BorderSide(color: border),
        ),

        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMedium),
          borderSide: const BorderSide(color: border),
        ),

        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMedium),
          borderSide: const BorderSide(color: primary, width: 1.6),
        ),

        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMedium),
          borderSide: const BorderSide(color: danger),
        ),

        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMedium),
          borderSide: const BorderSide(color: danger, width: 1.5),
        ),
      ),

      // ========================================================
      // BUTTONS
      // ========================================================
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,

          elevation: 0,

          minimumSize: const Size(0, 48),

          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),

          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusMedium),
          ),

          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
        ),
      ),

      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          minimumSize: const Size(0, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusMedium),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),

      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primary,
          minimumSize: const Size(0, 48),
          side: const BorderSide(color: border),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusMedium),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),

      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: primary,
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),

      // ========================================================
      // CHOICE CHIP
      // ========================================================
      chipTheme: ChipThemeData(
        backgroundColor: surface,
        selectedColor: primary,
        disabledColor: Colors.grey.shade200,
        side: const BorderSide(color: border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        labelStyle: const TextStyle(
          color: textPrimary,
          fontWeight: FontWeight.w600,
        ),
        secondaryLabelStyle: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w700,
        ),
      ),

      // ========================================================
      // DIVIDER
      // ========================================================
      dividerTheme: const DividerThemeData(
        color: border,
        thickness: 1,
        space: 1,
      ),

      // ========================================================
      // DIALOG
      // ========================================================
      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        elevation: 10,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusXLarge),
        ),
        titleTextStyle: const TextStyle(
          color: textPrimary,
          fontSize: 20,
          fontWeight: FontWeight.w800,
        ),
        contentTextStyle: const TextStyle(
          color: textSecondary,
          fontSize: 14,
          height: 1.45,
        ),
      ),

      // ========================================================
      // BOTTOM SHEET
      // ========================================================
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
      ),

      // ========================================================
      // SNACKBAR
      // ========================================================
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: textPrimary,
        contentTextStyle: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w500,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),

      // ========================================================
      // PROGRESS INDICATOR
      // ========================================================
      progressIndicatorTheme: const ProgressIndicatorThemeData(color: primary),

      // ========================================================
      // LIST TILE
      // ========================================================
      listTileTheme: const ListTileThemeData(
        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        iconColor: textSecondary,
        textColor: textPrimary,
      ),

      // ========================================================
      // TAB BAR
      // ========================================================
      tabBarTheme: const TabBarThemeData(
        labelColor: primary,
        unselectedLabelColor: textSecondary,
        indicatorColor: primary,
        labelStyle: TextStyle(fontWeight: FontWeight.w700),
      ),

      // ========================================================
      // FLOATING ACTION BUTTON
      // ========================================================
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: primary,
        foregroundColor: Colors.white,
        elevation: 3,
      ),
    );
  }
}

/// ============================================================
/// ANALYTICAL UI HELPERS
/// ============================================================

class GPUI {
  GPUI._();

  static BoxDecoration card({
    Color color = GrandPalaceTheme.surface,
    Color? borderColor,
    double radius = GrandPalaceTheme.radiusLarge,
  }) {
    return BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(
        color: borderColor ?? GrandPalaceTheme.border,
        width: 0.8,
      ),
    );
  }

  static BoxDecoration metricCard({required Color accent}) {
    return BoxDecoration(
      color: GrandPalaceTheme.surface,
      borderRadius: BorderRadius.circular(GrandPalaceTheme.radiusLarge),
      border: const Border(
        top: BorderSide(color: Colors.transparent, width: 0),
      ),
      boxShadow: [
        BoxShadow(
          color: accent.withValues(alpha: 0.08),
          blurRadius: 20,
          offset: const Offset(0, 7),
        ),
      ],
    );
  }

  static Widget sectionTitle(String title, {String? subtitle}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: GrandPalaceTheme.textPrimary,
            fontSize: 18,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.2,
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 3),
          Text(
            subtitle,
            style: const TextStyle(
              color: GrandPalaceTheme.textSecondary,
              fontSize: 13,
            ),
          ),
        ],
      ],
    );
  }

  static Widget statusBadge(String text, {required Color color}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: color.withValues(alpha: 0.18)),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}
