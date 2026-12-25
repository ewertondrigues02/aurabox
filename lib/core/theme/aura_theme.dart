import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'aura_colors.dart';

class AuraTheme {
  static ThemeData get dark {
    const colorScheme = ColorScheme.dark(
      primary: AuraColors.accent,
      onPrimary: AuraColors.textPrimary,
      secondary: AuraColors.accent,
      onSecondary: AuraColors.textPrimary,
      surface: AuraColors.surface,
      onSurface: AuraColors.textPrimary,
      error: AuraColors.error,
      onError: AuraColors.textPrimary,
      outline: AuraColors.border,
    );

    const textTheme = TextTheme(
      headlineLarge: TextStyle(
        color: AuraColors.textPrimary,
        fontSize: 28,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.5,
      ),
      headlineMedium: TextStyle(
        color: AuraColors.textPrimary,
        fontSize: 22,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.3,
      ),
      titleLarge: TextStyle(
        color: AuraColors.textPrimary,
        fontSize: 18,
        fontWeight: FontWeight.w600,
      ),
      titleMedium: TextStyle(
        color: AuraColors.textPrimary,
        fontSize: 15,
        fontWeight: FontWeight.w600,
      ),
      bodyLarge: TextStyle(
        color: AuraColors.textPrimary,
        fontSize: 15,
        fontWeight: FontWeight.w400,
        height: 1.4,
      ),
      bodyMedium: TextStyle(
        color: AuraColors.textSecondary,
        fontSize: 13,
        fontWeight: FontWeight.w400,
        height: 1.4,
      ),
      labelMedium: TextStyle(
        color: AuraColors.textSecondary,
        fontSize: 12,
        fontWeight: FontWeight.w500,
        letterSpacing: 0.2,
      ),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AuraColors.background,
      canvasColor: AuraColors.background,
      textTheme: textTheme,
      appBarTheme: const AppBarTheme(
        backgroundColor: AuraColors.background,
        foregroundColor: AuraColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        systemOverlayStyle: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.light,
          systemNavigationBarColor: AuraColors.background,
          systemNavigationBarIconBrightness: Brightness.light,
        ),
      ),
      cardTheme: CardThemeData(
        color: AuraColors.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: AuraColors.border),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AuraColors.border,
        thickness: 1,
        space: 1,
      ),
      iconTheme: const IconThemeData(
        color: AuraColors.textPrimary,
        size: 22,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AuraColors.surface,
        indicatorColor: AuraColors.accentSoft,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final isSelected = states.contains(WidgetState.selected);
          return TextStyle(
            color: isSelected ? AuraColors.textPrimary : AuraColors.textSecondary,
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final isSelected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: isSelected ? AuraColors.accent : AuraColors.textSecondary,
            size: 22,
          );
        }),
      ),
    );
  }

  const AuraTheme._();
}