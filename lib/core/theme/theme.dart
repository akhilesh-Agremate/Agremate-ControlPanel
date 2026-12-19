import 'package:flutter/material.dart';

class AppTheme {
  static const Color brandSteelBlue = Color(0xFF2083D5);
  static const Color brandBlueGrey = Color(0xFF6CA0DA);
  static const Color brandPaleSky = Color(0xFFCEE1F3,);
  static const Color brandWhite = Color(0xFFFFFFFF);
  static const Color brandRed = Color(0xFFE24B4A);
  static const Color brandRedLight = Color(0xFFFCEBEB);

  static const Color bgDark = brandWhite;
  static const Color bgCard = Color(0xFFF8FBFF);
  static const Color bgCardLight = brandPaleSky;
  static const Color bgSidebar = brandWhite;
  static const Color border = Color(0xFFCEE1F3);
  static const Color borderLight = Color(0xFFE6F0FA);
  static const Color landlordBg = brandPaleSky;
  static const Color landlordBorder = brandBlueGrey;
  static const Color landlordFill = brandSteelBlue;
  static const Color landlordText = Color(0xFF0D4A8A);
  static const Color tenantBg = Color(0xFFE8F1FB);
  static const Color tenantBorder = brandBlueGrey;
  static const Color tenantFill = brandBlueGrey;
  static const Color tenantText = Color(0xFF2B5C8A);
  static const Color statusRentedBg = brandPaleSky;
  static const Color statusRentedText = brandSteelBlue;

  static const Color statusAvailableBg = brandPaleSky;
  static const Color statusAvailableText = brandSteelBlue;

  static const Color statusRequestedBg = Color(0xFFEAF2FB);
  static const Color statusRequestedText = brandBlueGrey;
  static const Color statusMaintenanceBg = brandRedLight;
  static const Color statusMaintenanceText = brandRed;
  static const Color statusActiveBg = brandPaleSky;
  static const Color statusActiveText = brandSteelBlue;
  static const Color kpiRentBorder = brandSteelBlue;
  static const Color kpiRentNumber = brandSteelBlue;

  static const Color kpiPendingBorder = brandBlueGrey;
  static const Color kpiPendingNumber = Color(0xFF0D4A8A);

  static const Color kpiSubsBorder = brandBlueGrey;
  static const Color kpiSubsNumber = brandSteelBlue;

  static const Color kpiExpiredBorder = brandRed;
  static const Color kpiExpiredNumber = brandRed;
  static const Color accentGreen = brandSteelBlue;
  static const Color accentOrange = brandBlueGrey;
  static const Color accentPurple = brandBlueGrey;
  static const Color accentCyan = brandSteelBlue;
  static const Color accentRed = brandRed;
  static const Color accentBlue = brandSteelBlue;
  static const Color accentPink = brandBlueGrey;
  static const Color accentYellow = brandPaleSky;
  static const Color textPrimary = Color(0xFF1A1A24);
  static const Color textSecondary = Color(0xFF4A6A8A);
  static const Color textMuted = Color(0xFF8AA8C8);

  static const Color badgeRented = Color(0xFF15803D);
  static const Color badgeRentedBg = Color(0xFFDCFCE7);
  static const Color badgeAvailable = Color(0xFF16A34A);
  static const Color badgeRequested = Color(0xFFCA8A04);
  static const Color badgeRequestedBg = Color(0xFFFEF9C3);
  static const Color badgeRequestedText = Color(0xFFA16207);
  static const Color badgeBooked = Color(0xFF2563EB);
  static const Color badgeBookedBg = Color(0xFFDBEAFE);
  static const Color badgeBookedText = Color(0xFF1D4ED8);
  static const Color badgeBookedBorder = Color(0xFFBFDBFE);
  static const Color badgeSigned = Color(0xFF7C3AED);
  static const Color badgeSignedBg = Color(0xFFEDE9FE);
  static const Color badgeSignedText = Color(0xFF6D28D9);
  static const Color badgePaymentPending = Color(0xFFEA580C);
  static const Color badgePaymentPendingBg = Color(0xFFFFEDD5);
  static const Color badgePaymentPendingText = Color(0xFFC2410C);
  static const Color badgePreBooked = Color(0xFF0284C7);
  static const Color badgePreBookedBg = Color(0xFFE0F2FE);
  static const Color badgePreBookedText = Color(0xFF0369A1);
  static const Color badgeNeutral = Color(0xFF6B7280);
  static const Color badgeNeutralBg = Color(0xFFF3F4F6);
  static const Color badgeNeutralText = Color(0xFF4B5563);
  static const Color badgeNeutralBorder = Color(0xFFD1D5DB);
  static const Color badgeUnknown = Color(0xFF9E9E9E);
  static const Color badgeUnknownBg = Color(0xFFF5F5F5);
  static const Color badgeUnknownText = Color(0xFF757575);

  static const LinearGradient sidebarGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [brandWhite, Color(0xFFF0F7FF)],
  );

  static const LinearGradient cardGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [brandWhite, Color(0xFFF0F7FF)],
  );

  static LinearGradient accentGradient(Color color) => LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [color.withValues(alpha: 0.1), color.withValues(alpha: 0.05)],
  );

  static BoxDecoration glassDecoration({
    Color? glowColor,
    double borderRadius = 16,
    double opacity = 0.06,
  }) {
    return BoxDecoration(
      color: Colors.white.withValues(alpha: 0.9),
      borderRadius: BorderRadius.circular(borderRadius),
      border: Border.all(
        color: glowColor?.withValues(alpha: 0.2) ?? border,
        width: 1,
      ),
    );
  }

  static BoxDecoration solidCardDecoration({
    Color? glowColor,
    double borderRadius = 16,
  }) {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(borderRadius),
      border: Border.all(
        color: glowColor?.withValues(alpha: 0.2) ?? border,
        width: 1,
      ),
    );
  }

  static ThemeData get lightTheme {
    return ThemeData(
      brightness: Brightness.light,
      scaffoldBackgroundColor: bgDark,
      primaryColor: brandSteelBlue,
      colorScheme: const ColorScheme.light(
        primary: brandSteelBlue,
        secondary: brandBlueGrey,
        surface: bgCard,
        error: brandRed,
        onSurface: textPrimary,
      ),
      fontFamily: 'Montserrat',
      textTheme: ThemeData.light().textTheme.apply(
        fontFamily: 'Montserrat',
        bodyColor: textPrimary,
        displayColor: textPrimary,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: IconThemeData(color: textPrimary),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: bgCardLight,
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
          borderSide: const BorderSide(color: brandSteelBlue, width: 1.5),
        ),
        labelStyle: const TextStyle(color: textSecondary),
        hintStyle: const TextStyle(color: textMuted),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: accentBlue,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
          elevation: 0,
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
    );
  }

  static TextStyle get heading1 => const TextStyle(
    fontFamily: 'Montserrat',
    fontSize: 28,
    fontWeight: FontWeight.w700,
    color: textPrimary,
  );

  static TextStyle get heading2 => const TextStyle(
    fontFamily: 'Montserrat',
    fontSize: 22,
    fontWeight: FontWeight.w600,
    color: textPrimary,
  );

  static TextStyle get heading3 => const TextStyle(
    fontFamily: 'Montserrat',
    fontSize: 16,
    fontWeight: FontWeight.w600,
    color: textPrimary,
  );

  static TextStyle get bodyText => const TextStyle(
    fontFamily: 'Montserrat',
    fontSize: 14,
    fontWeight: FontWeight.w400,
    color: textSecondary,
  );

  static TextStyle get caption => const TextStyle(
    fontFamily: 'Montserrat',
    fontSize: 12,
    fontWeight: FontWeight.w400,
    color: textMuted,
  );

  static TextStyle get kpiValue => const TextStyle(
    fontFamily: 'Montserrat',
    fontSize: 32,
    fontWeight: FontWeight.w700,
    color: textPrimary,
  );

  static TextStyle get kpiLabel => const TextStyle(
    fontFamily: 'Montserrat',
    fontSize: 11,
    fontWeight: FontWeight.w600,
    color: textMuted,
    letterSpacing: 1.2,
  );
}
