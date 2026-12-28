import 'package:flutter/material.dart';

class AppTheme {
  AppTheme._();

  // TLU Academic Blue + Water Resources Teal palette
  static const _brandBlue = Color(0xFF13529E);
  static const _brandTeal = Color(0xFF0D9488);
  static const _brandAmber = Color(0xFFD97706);

  static const _lightCanvas = Color(0xFFF4F7FB);
  static const _lightSurface = Color(0xFFFFFFFF);
  static const _lightSurfaceSubtle = Color(0xFFEEF3FA);
  static const _lightBorder = Color(0xFFE2E8F0);
  static const _lightText = Color(0xFF0F172A);
  static const _lightMutedText = Color(0xFF475569);

  static const _darkCanvas = Color(0xFF0B1220);
  static const _darkSurface = Color(0xFF131E30);
  static const _darkSurfaceSubtle = Color(0xFF1B2940);
  static const _darkBorder = Color(0xFF24344D);
  static const _darkText = Color(0xFFF1F5F9);
  static const _darkMutedText = Color(0xFF94A3B8);

  /// Semantic status & accent colors that stay legible in both Light & Dark.
  static Color successColor(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? const Color(0xFF4ADE80)
          : const Color(0xFF15803D);

  static Color warningColor(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? const Color(0xFFFBBF24)
          : const Color(0xFFB45309);

  static Color infoColor(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? const Color(0xFF2DD4BF)
          : const Color(0xFF0F766E);

  static Color purpleAccent(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? const Color(0xFFC084FC)
          : const Color(0xFF7C3AED);

  static Color indigoAccent(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? const Color(0xFF818CF8)
          : const Color(0xFF4F46E5);

  static Color orangeAccent(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? const Color(0xFFFB923C)
          : const Color(0xFFEA580C);

  static Color softBorder(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? _darkBorder
          : _lightBorder;

  static LinearGradient heroGradient(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: isDark
          ? const [Color(0xFF15325C), Color(0xFF0F4C6C)]
          : const [Color(0xFF124D96), Color(0xFF0E7490)],
    );
  }

  static ThemeData get light => _buildTheme(Brightness.light);

  static ThemeData get dark => _buildTheme(Brightness.dark);

  static ThemeData _buildTheme(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final baseScheme = ColorScheme.fromSeed(
      seedColor: _brandBlue,
      secondary: _brandTeal,
      tertiary: _brandAmber,
      brightness: brightness,
    );

    final colorScheme = isDark
        ? baseScheme.copyWith(
            primary: const Color(0xFF60A5FA),
            onPrimary: const Color(0xFF08203E),
            primaryContainer: const Color(0xFF1A365D),
            onPrimaryContainer: const Color(0xFFDBEAFE),
            secondary: const Color(0xFF2DD4BF),
            onSecondary: const Color(0xFF042F2E),
            secondaryContainer: const Color(0xFF134E4A),
            onSecondaryContainer: const Color(0xFFCCFBF1),
            tertiary: const Color(0xFFFBBF24),
            tertiaryContainer: const Color(0xFF451A03),
            onTertiaryContainer: const Color(0xFFFEF3C7),
            surface: _darkSurface,
            onSurface: _darkText,
            onSurfaceVariant: _darkMutedText,
            surfaceContainerLowest: const Color(0xFF0F1828),
            surfaceContainerLow: _darkSurface,
            surfaceContainer: const Color(0xFF172438),
            surfaceContainerHigh: _darkSurfaceSubtle,
            surfaceContainerHighest: const Color(0xFF23344D),
            outline: const Color(0xFF3B4F6B),
            outlineVariant: _darkBorder,
          )
        : baseScheme.copyWith(
            primary: _brandBlue,
            onPrimary: Colors.white,
            primaryContainer: const Color(0xFFDBEAFE),
            onPrimaryContainer: const Color(0xFF0D366B),
            secondary: _brandTeal,
            onSecondary: Colors.white,
            secondaryContainer: const Color(0xFFCCFBF1),
            onSecondaryContainer: const Color(0xFF115E59),
            tertiary: _brandAmber,
            tertiaryContainer: const Color(0xFFFEF3C7),
            onTertiaryContainer: const Color(0xFF78350F),
            surface: _lightSurface,
            onSurface: _lightText,
            onSurfaceVariant: _lightMutedText,
            surfaceContainerLowest: _lightSurface,
            surfaceContainerLow: const Color(0xFFF8FAFC),
            surfaceContainer: _lightSurfaceSubtle,
            surfaceContainerHigh: const Color(0xFFE6EEF8),
            surfaceContainerHighest: const Color(0xFFE2E8F0),
            outline: const Color(0xFF94A3B8),
            outlineVariant: _lightBorder,
          );

    final canvasColor = isDark ? _darkCanvas : _lightCanvas;
    final cardColor = isDark ? _darkSurface : _lightSurface;
    final borderColor = isDark ? _darkBorder : _lightBorder;

    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: canvasColor,
    );

    final textTheme = base.textTheme.copyWith(
      headlineMedium: base.textTheme.headlineMedium?.copyWith(
        fontWeight: FontWeight.w800,
        letterSpacing: -0.4,
        color: colorScheme.onSurface,
      ),
      headlineSmall: base.textTheme.headlineSmall?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.3,
        color: colorScheme.onSurface,
      ),
      titleLarge: base.textTheme.titleLarge?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.2,
        color: colorScheme.onSurface,
      ),
      titleMedium: base.textTheme.titleMedium?.copyWith(
        fontWeight: FontWeight.w700,
        color: colorScheme.onSurface,
      ),
      titleSmall: base.textTheme.titleSmall?.copyWith(
        fontWeight: FontWeight.w600,
        color: colorScheme.onSurface,
      ),
      bodyLarge: base.textTheme.bodyLarge?.copyWith(
        height: 1.45,
        color: colorScheme.onSurface,
      ),
      bodyMedium: base.textTheme.bodyMedium?.copyWith(
        height: 1.4,
        color: colorScheme.onSurface,
      ),
      bodySmall: base.textTheme.bodySmall?.copyWith(
        height: 1.35,
        color: colorScheme.onSurfaceVariant,
      ),
    );

    return base.copyWith(
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: canvasColor,
        foregroundColor: colorScheme.onSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        titleTextStyle: textTheme.titleLarge?.copyWith(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: colorScheme.onSurface,
        ),
      ),
      cardTheme: CardThemeData(
        color: cardColor,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: borderColor, width: 1),
        ),
        margin: const EdgeInsets.symmetric(vertical: 4),
      ),
      dividerTheme: DividerThemeData(
        color: borderColor,
        thickness: 1,
        space: 1,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 46),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: textTheme.labelLarge?.copyWith(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 46),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          side: BorderSide(color: colorScheme.outlineVariant, width: 1.2),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: textTheme.labelLarge?.copyWith(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          textStyle: textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark ? const Color(0xFF0F1828) : const Color(0xFFF8FAFC),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: borderColor),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: borderColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: colorScheme.primary, width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: colorScheme.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: colorScheme.error, width: 1.6),
        ),
      ),
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: isDark ? _darkSurfaceSubtle : const Color(0xFFF1F5F9),
        selectedColor: colorScheme.primaryContainer,
        side: BorderSide(color: borderColor),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
        labelStyle: textTheme.labelMedium?.copyWith(
          fontWeight: FontWeight.w600,
          color: colorScheme.onSurface,
        ),
        secondaryLabelStyle: textTheme.labelMedium?.copyWith(
          fontWeight: FontWeight.w600,
          color: colorScheme.onPrimaryContainer,
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          side: WidgetStatePropertyAll(BorderSide(color: borderColor)),
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return colorScheme.primaryContainer;
            }
            return cardColor;
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return colorScheme.onPrimaryContainer;
            }
            return colorScheme.onSurfaceVariant;
          }),
          textStyle: WidgetStatePropertyAll(
            textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
          ),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 68,
        backgroundColor: cardColor,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        indicatorColor: colorScheme.primaryContainer,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return textTheme.labelSmall?.copyWith(
            fontSize: 11.5,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? colorScheme.primary : colorScheme.onSurfaceVariant,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            size: 23,
            color: selected ? colorScheme.primary : colorScheme.onSurfaceVariant,
          );
        }),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: colorScheme.primary,
        unselectedLabelColor: colorScheme.onSurfaceVariant,
        indicatorColor: colorScheme.primary,
        dividerColor: borderColor,
        labelStyle: textTheme.labelLarge?.copyWith(
          fontWeight: FontWeight.w700,
          fontSize: 13.5,
        ),
        unselectedLabelStyle: textTheme.labelLarge?.copyWith(
          fontWeight: FontWeight.w500,
          fontSize: 13.5,
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: cardColor,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        dragHandleColor: colorScheme.outline.withValues(alpha: 0.45),
        dragHandleSize: const Size(40, 4),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: cardColor,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: borderColor),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: colorScheme.primary,
        linearTrackColor: colorScheme.surfaceContainerHighest,
        linearMinHeight: 8,
      ),
      listTileTheme: ListTileThemeData(
        iconColor: colorScheme.onSurfaceVariant,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }
}
