import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class GrandPalaceColors {
  GrandPalaceColors._();

  // ==========================================================
  // GRAND PALACE PREMIUM TITANIUM THEME
  // ==========================================================

  // Dark titanium / metallic charcoal
  static const Color titaniumDark = Color(0xff3F454B);

  // Main titanium
  static const Color titanium = Color(0xff747B82);

  // Light metallic titanium
  static const Color titaniumLight = Color(0xffBFC4C9);

  // Very light metallic surface
  static const Color titaniumVeryLight = Color(0xffE7E9EB);

  // Titanium highlight
  static const Color titaniumHighlight = Color(0xffF4F5F6);

  // Premium warm backgrounds
  static const Color cream = Color(0xffFFF9F0);

  static const Color warmWhite = Color(0xffFCFCFA);

  static const Color white = Color(0xffffffff);

  // Main text
  static const Color black = Color(0xff1E2226);

  static const Color charcoal = Color(0xff30353A);

  static const Color greyText = Color(0xff70767C);

  static const Color mutedGrey = Color(0xff969CA1);

  // Borders
  static const Color border = Color(0xffD8DBDE);

  static const Color divider = Color(0xffE6E7E8);

  // ==========================================================
  // STATUS COLORS
  //
  // BLUE = upcoming / active
  // RED  = warning / balance due / urgent
  // GREEN = paid / success
  // ==========================================================

  static const Color blue = Color(0xff3569B8);

  static const Color blueDark = Color(0xff244E8F);

  static const Color blueLight = Color(0xffDCE9FA);

  static const Color blueVeryLight = Color(0xffF1F6FD);

  static const Color red = Color(0xffC53D3D);

  static const Color redDark = Color(0xff9F2929);

  static const Color redLight = Color(0xffF8DEDE);

  static const Color redVeryLight = Color(0xffFFF3F3);

  static const Color green = Color(0xff3C8A5A);

  static const Color greenDark = Color(0xff2D6B44);

  static const Color greenLight = Color(0xffDDF1E4);

  // Very small luxury accent.
  // Used only where an individual screen specifically wants it.
  static const Color champagne = Color(0xffC5A46D);

  // ==========================================================
  // SOFT COLORS
  // ==========================================================

  static Color titaniumSoft = titanium.withValues(alpha: 0.12);

  static Color titaniumVerySoft = titanium.withValues(alpha: 0.06);

  static Color titaniumDarkSoft = titaniumDark.withValues(alpha: 0.10);

  static Color blackSoft = black.withValues(alpha: 0.06);

  static Color blueSoft = blue.withValues(alpha: 0.10);

  static Color redSoft = red.withValues(alpha: 0.10);

  static Color greenSoft = green.withValues(alpha: 0.10);

  static Color champagneSoft = champagne.withValues(alpha: 0.12);
}

// ============================================================
// GRAND PALACE THEME
// ============================================================

class GrandPalaceTheme {
  GrandPalaceTheme._();

  // ==========================================================
  // LIGHT THEME
  // ==========================================================

  static ThemeData lightTheme() {
    final baseTextTheme = GoogleFonts.notoSansTextTheme();

    return ThemeData(
      useMaterial3: true,

      // ========================================================
      // COLOR SCHEME
      // ========================================================
      colorScheme: const ColorScheme.light(
        primary: GrandPalaceColors.titaniumDark,
        onPrimary: Colors.white,

        secondary: GrandPalaceColors.titanium,
        onSecondary: Colors.white,

        surface: GrandPalaceColors.white,
        onSurface: GrandPalaceColors.black,

        error: GrandPalaceColors.red,
        onError: Colors.white,
      ),

      // ========================================================
      // BACKGROUND
      // ========================================================
      scaffoldBackgroundColor: GrandPalaceColors.cream,

      canvasColor: GrandPalaceColors.cream,

      // ========================================================
      // TYPOGRAPHY
      // ========================================================
      textTheme: baseTextTheme.copyWith(
        displayLarge: GoogleFonts.notoSans(
          color: GrandPalaceColors.black,
          fontWeight: FontWeight.w700,
        ),

        displayMedium: GoogleFonts.notoSans(
          color: GrandPalaceColors.black,
          fontWeight: FontWeight.w700,
        ),

        displaySmall: GoogleFonts.notoSans(
          color: GrandPalaceColors.black,
          fontWeight: FontWeight.w700,
        ),

        headlineLarge: GoogleFonts.notoSans(
          color: GrandPalaceColors.black,
          fontWeight: FontWeight.w700,
        ),

        headlineMedium: GoogleFonts.notoSans(
          color: GrandPalaceColors.black,
          fontWeight: FontWeight.w700,
        ),

        headlineSmall: GoogleFonts.notoSans(
          color: GrandPalaceColors.black,
          fontWeight: FontWeight.w700,
        ),

        titleLarge: GoogleFonts.notoSans(
          color: GrandPalaceColors.black,
          fontWeight: FontWeight.w700,
        ),

        titleMedium: GoogleFonts.notoSans(
          color: GrandPalaceColors.charcoal,
          fontWeight: FontWeight.w600,
        ),

        titleSmall: GoogleFonts.notoSans(
          color: GrandPalaceColors.greyText,
          fontWeight: FontWeight.w600,
        ),

        bodyLarge: GoogleFonts.notoSans(color: GrandPalaceColors.black),

        bodyMedium: GoogleFonts.notoSans(color: GrandPalaceColors.black),

        bodySmall: GoogleFonts.notoSans(color: GrandPalaceColors.greyText),

        labelLarge: GoogleFonts.notoSans(
          color: GrandPalaceColors.black,
          fontWeight: FontWeight.w600,
        ),

        labelMedium: GoogleFonts.notoSans(
          color: GrandPalaceColors.greyText,
          fontWeight: FontWeight.w600,
        ),

        labelSmall: GoogleFonts.notoSans(
          color: GrandPalaceColors.greyText,
          fontWeight: FontWeight.w500,
        ),
      ),

      // ========================================================
      // APP BAR
      // ========================================================
      appBarTheme: AppBarTheme(
        backgroundColor: GrandPalaceColors.warmWhite,

        foregroundColor: GrandPalaceColors.black,

        elevation: 0,

        scrolledUnderElevation: 0,

        centerTitle: false,

        titleTextStyle: GoogleFonts.notoSans(
          color: GrandPalaceColors.black,
          fontSize: 20,
          fontWeight: FontWeight.w700,
        ),

        iconTheme: const IconThemeData(color: GrandPalaceColors.titaniumDark),
      ),

      // ========================================================
      // CARD
      // ========================================================
      cardTheme: CardThemeData(
        color: GrandPalaceColors.white,

        elevation: 1.5,

        shadowColor: GrandPalaceColors.titaniumDark.withValues(alpha: 0.12),

        margin: const EdgeInsets.symmetric(vertical: 4),

        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),

          side: const BorderSide(color: GrandPalaceColors.divider, width: 0.7),
        ),
      ),

      // ========================================================
      // ELEVATED BUTTON
      // ========================================================
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: GrandPalaceColors.titaniumDark,

          foregroundColor: Colors.white,

          disabledBackgroundColor: GrandPalaceColors.titaniumLight,

          disabledForegroundColor: GrandPalaceColors.greyText,

          elevation: 1,

          shadowColor: GrandPalaceColors.titaniumDark.withValues(alpha: 0.25),

          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),

          minimumSize: const Size(0, 48),

          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),

          textStyle: GoogleFonts.notoSans(
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),

      // ========================================================
      // OUTLINED BUTTON
      // ========================================================
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: GrandPalaceColors.titaniumDark,

          backgroundColor: GrandPalaceColors.white,

          side: const BorderSide(
            color: GrandPalaceColors.titaniumLight,
            width: 1.2,
          ),

          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),

          minimumSize: const Size(0, 46),

          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),

          textStyle: GoogleFonts.notoSans(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),

      // ========================================================
      // TEXT BUTTON
      // ========================================================
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: GrandPalaceColors.titaniumDark,

          textStyle: GoogleFonts.notoSans(fontWeight: FontWeight.w600),
        ),
      ),

      // ========================================================
      // ICON BUTTON
      // ========================================================
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: GrandPalaceColors.titaniumDark,
        ),
      ),

      // ========================================================
      // FLOATING ACTION BUTTON
      //
      // QUICK ACTION BUTTON KEPT STRONG AND DISTINCT.
      // ========================================================
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: GrandPalaceColors.titaniumDark,

        foregroundColor: Colors.white,

        elevation: 3,

        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(17)),
        ),
      ),

      // ========================================================
      // TEXT FIELDS
      // ========================================================
      inputDecorationTheme: InputDecorationTheme(
        filled: true,

        fillColor: GrandPalaceColors.white,

        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 15,
        ),

        labelStyle: const TextStyle(color: GrandPalaceColors.greyText),

        hintStyle: const TextStyle(color: GrandPalaceColors.mutedGrey),

        prefixIconColor: GrandPalaceColors.titanium,

        suffixIconColor: GrandPalaceColors.greyText,

        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),

          borderSide: const BorderSide(color: GrandPalaceColors.border),
        ),

        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),

          borderSide: const BorderSide(
            color: GrandPalaceColors.titaniumDark,
            width: 1.5,
          ),
        ),

        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),

          borderSide: const BorderSide(color: GrandPalaceColors.red),
        ),

        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),

          borderSide: const BorderSide(
            color: GrandPalaceColors.red,
            width: 1.5,
          ),
        ),
      ),

      // ========================================================
      // DROPDOWN
      // ========================================================
      dropdownMenuTheme: const DropdownMenuThemeData(
        menuStyle: MenuStyle(
          backgroundColor: WidgetStatePropertyAll(GrandPalaceColors.white),

          elevation: WidgetStatePropertyAll(5),
        ),
      ),

      // ========================================================
      // CHECKBOX
      // ========================================================
      checkboxTheme: CheckboxThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),

        side: const BorderSide(
          color: GrandPalaceColors.titaniumLight,
          width: 1.4,
        ),

        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return GrandPalaceColors.titaniumDark;
          }

          return Colors.transparent;
        }),

        checkColor: const WidgetStatePropertyAll(Colors.white),
      ),

      // ========================================================
      // RADIO
      // ========================================================
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return GrandPalaceColors.titaniumDark;
          }

          return GrandPalaceColors.greyText;
        }),
      ),

      // ========================================================
      // SWITCH
      // ========================================================
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return Colors.white;
          }

          return GrandPalaceColors.greyText;
        }),

        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return GrandPalaceColors.titanium;
          }

          return GrandPalaceColors.titaniumLight;
        }),
      ),

      // ========================================================
      // CHIPS
      // ========================================================
      chipTheme: ChipThemeData(
        backgroundColor: GrandPalaceColors.white,

        selectedColor: GrandPalaceColors.titaniumDark,

        disabledColor: GrandPalaceColors.divider,

        secondarySelectedColor: GrandPalaceColors.titanium,

        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),

        labelStyle: GoogleFonts.notoSans(
          color: GrandPalaceColors.black,
          fontWeight: FontWeight.w500,
        ),

        secondaryLabelStyle: GoogleFonts.notoSans(
          color: Colors.white,
          fontWeight: FontWeight.w600,
        ),

        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),

          side: const BorderSide(color: GrandPalaceColors.border),
        ),
      ),

      // ========================================================
      // DIALOG
      // ========================================================
      dialogTheme: DialogThemeData(
        backgroundColor: GrandPalaceColors.white,

        surfaceTintColor: Colors.transparent,

        elevation: 8,

        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),

        titleTextStyle: GoogleFonts.notoSans(
          color: GrandPalaceColors.black,

          fontSize: 21,

          fontWeight: FontWeight.w700,
        ),

        contentTextStyle: GoogleFonts.notoSans(
          color: GrandPalaceColors.greyText,

          fontSize: 14,
        ),
      ),

      // ========================================================
      // SNACKBAR
      // ========================================================
      snackBarTheme: SnackBarThemeData(
        backgroundColor: GrandPalaceColors.charcoal,

        contentTextStyle: GoogleFonts.notoSans(
          color: Colors.white,

          fontSize: 13,

          fontWeight: FontWeight.w500,
        ),

        behavior: SnackBarBehavior.floating,

        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),

        elevation: 4,
      ),

      // ========================================================
      // DIVIDER
      // ========================================================
      dividerTheme: const DividerThemeData(
        color: GrandPalaceColors.divider,

        thickness: 1,

        space: 1,
      ),

      // ========================================================
      // PROGRESS INDICATOR
      // ========================================================
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: GrandPalaceColors.titaniumDark,

        linearTrackColor: GrandPalaceColors.titaniumLight,
      ),

      // ========================================================
      // LIST TILE
      // ========================================================
      listTileTheme: const ListTileThemeData(
        iconColor: GrandPalaceColors.titaniumDark,

        textColor: GrandPalaceColors.black,

        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 3),
      ),

      // ========================================================
      // TOOLTIP
      // ========================================================
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: GrandPalaceColors.charcoal,

          borderRadius: BorderRadius.circular(8),
        ),

        textStyle: GoogleFonts.notoSans(color: Colors.white, fontSize: 12),
      ),
    );
  }
}
