import 'package:flutter/material.dart';
import 'app_colors.dart';
import 'ship_palette.dart';

/// Un solo tema para día y noche: todo sale de [ShipPalette], de modo que los
/// controles estándar (campos, menús, avisos, calendarios) parecen de la nave.
class AppTheme {
  static final ThemeData darkTheme = _build(ShipPalette.night_);
  static final ThemeData lightTheme = _build(ShipPalette.day);

  static ThemeData _build(ShipPalette ship) {
    final background = ship.wall;
    final surface = ship.hull;
    final text = TextStyle(color: ship.ink);
    // Naranja legible como texto: el de marca se queda corto sobre blanco.
    final accent = ship.night ? const Color(0xFFFFB45C) : const Color(0xFFA34A00);
    final scheme = (ship.night ? const ColorScheme.dark() : const ColorScheme.light()).copyWith(
      primary: accent,
      onPrimary: ship.night ? ShipPalette.plateInk : Colors.white,
      secondary: AppColors.secondary,
      surface: surface,
      onSurface: ship.ink,
      onSurfaceVariant: ship.inkSoft,
      outline: ship.line,
      surfaceContainerHighest: ship.inset,
      surfaceContainerHigh: surface,
    );
    RoundedRectangleBorder plate(double r) => RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(r), side: BorderSide(color: ship.line));

    return ThemeData(
      useMaterial3: true,
      fontFamily: 'Roboto',
      brightness: ship.night ? Brightness.dark : Brightness.light,
      scaffoldBackgroundColor: background,
      primaryColor: AppColors.primary,
      cardColor: surface,
      canvasColor: surface,
      dividerColor: ship.line,
      colorScheme: scheme,
      textTheme: TextTheme(bodyLarge: text, bodyMedium: text, bodySmall: text),
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        iconTheme: IconThemeData(color: ship.ink),
        titleTextStyle: TextStyle(
            color: ship.ink, fontSize: 20, fontWeight: FontWeight.w900, fontFamily: 'Roboto'),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: ship.inset,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        labelStyle: TextStyle(color: ship.inkSoft, fontSize: 14),
        floatingLabelStyle: TextStyle(color: ship.inkSoft, fontWeight: FontWeight.w700),
        hintStyle: TextStyle(color: ship.inkSoft, fontSize: 14),
        suffixStyle: TextStyle(color: ship.inkSoft, fontWeight: FontWeight.w700),
        border: InsetInputBorder(ship),
        enabledBorder: InsetInputBorder(ship),
        disabledBorder: InsetInputBorder(ship),
        focusedBorder: InsetInputBorder(ship,
            borderSide: const BorderSide(color: AppColors.actionOrangeDark, width: 2)),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: surface,
        surfaceTintColor: Colors.transparent,
        shape: plate(18),
        elevation: 3,
        textStyle: TextStyle(color: ship.ink, fontSize: 15, fontWeight: FontWeight.w600),
        labelTextStyle: WidgetStatePropertyAll(
            TextStyle(color: ship.ink, fontSize: 15, fontWeight: FontWeight.w600)),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        shape: plate(26),
        titleTextStyle: TextStyle(
            color: ship.ink, fontSize: 19, fontWeight: FontWeight.w900, fontFamily: 'Roboto'),
      ),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        shape: plate(26),
        headerBackgroundColor: AppColors.crtBgDark,
        headerForegroundColor: AppColors.crtTextGreen,
      ),
      timePickerTheme: TimePickerThemeData(
        backgroundColor: surface,
        shape: plate(26),
        dialBackgroundColor: ship.inset,
        hourMinuteColor: AppColors.crtBgDark,
        hourMinuteTextColor: AppColors.crtTextGreen,
        dialHandColor: AppColors.actionOrange,
      ),
      // Los avisos son una pantalla de la consola, igual de día y de noche.
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.crtBgDark,
        contentTextStyle: const TextStyle(
            color: Color(0xFFD5F5E3), fontSize: 15, fontWeight: FontWeight.w600, fontFamily: 'Roboto'),
        actionTextColor: AppColors.actionOrange,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: AppColors.crtGrid)),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: accent,
          textStyle: const TextStyle(fontWeight: FontWeight.w900, fontFamily: 'Roboto'),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.actionOrange,
          foregroundColor: ShipPalette.plateInk,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          textStyle: const TextStyle(fontWeight: FontWeight.w900, fontFamily: 'Roboto'),
        ),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? AppColors.actionOrange : ship.inset),
        checkColor: const WidgetStatePropertyAll(ShipPalette.plateInk),
        side: BorderSide(color: ship.inkSoft, width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      ),
    );
  }
}
