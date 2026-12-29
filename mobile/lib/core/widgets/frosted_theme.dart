import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'frosted_palette.dart';

/// Derives from [base] a theme whose Material components stay readable on the
/// glass surfaces of [palette].
ThemeData frostedTheme(ThemeData base, FrostedPalette palette) {
  final isDark = base.brightness == Brightness.dark;
  final ink = isDark ? palette.dark : palette.light;
  final glass = isDark ? palette.darkGlass : Colors.white;
  final onAccent = isDark ? palette.light.accent : Colors.white;
  final tint = Color.alphaBlend(
    ink.accent.withValues(alpha: isDark ? 0.18 : 0.12),
    glass,
  );
  final outline = ink.ink.withValues(alpha: 0.55);
  final hairline = ink.ink.withValues(alpha: 0.18);
  final softFill = glass.withValues(alpha: 0.70);
  final sheet = glass.withValues(alpha: 0.97);
  final textTheme = base.textTheme.apply(
    bodyColor: ink.ink,
    displayColor: ink.ink,
  );
  final label = textTheme.labelLarge ?? const TextStyle();

  RoundedRectangleBorder rounded(double radius, [Color? side]) {
    return RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radius),
      side: side == null ? BorderSide.none : BorderSide(color: side),
    );
  }

  OutlineInputBorder inputBorder(Color color, [double width = 1]) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: color, width: width),
    );
  }

  ButtonStyle solid(ButtonStyle? inherited) {
    return FilledButton.styleFrom(
      backgroundColor: ink.accent,
      foregroundColor: onAccent,
      minimumSize: const Size(48, 48),
    ).merge(inherited);
  }

  return base.copyWith(
    colorScheme: base.colorScheme.copyWith(
      primary: ink.accent,
      onPrimary: onAccent,
      primaryContainer: tint,
      onPrimaryContainer: ink.ink,
      secondary: ink.accent,
      onSecondary: onAccent,
      secondaryContainer: tint,
      onSecondaryContainer: ink.ink,
      tertiary: ink.accent,
      onTertiary: onAccent,
      tertiaryContainer: tint,
      onTertiaryContainer: ink.ink,
      error: ink.danger,
      onError: isDark ? palette.darkGlass : Colors.white,
      errorContainer: Color.alphaBlend(
        ink.danger.withValues(alpha: 0.12),
        glass,
      ),
      onErrorContainer: ink.ink,
      surface: glass,
      onSurface: ink.ink,
      onSurfaceVariant: ink.ink,
      surfaceContainerLowest: glass,
      surfaceContainerLow: glass,
      surfaceContainer: glass,
      surfaceContainerHigh: tint,
      surfaceContainerHighest: tint,
      outline: outline,
      outlineVariant: hairline,
      surfaceTint: Colors.transparent,
    ),
    scaffoldBackgroundColor: Colors.transparent,
    textTheme: textTheme,
    iconTheme: base.iconTheme.copyWith(color: ink.ink),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        foregroundColor: ink.ink,
        minimumSize: const Size(48, 48),
      ),
    ),
    listTileTheme: ListTileThemeData(textColor: ink.ink, iconColor: ink.ink),
    dividerTheme: DividerThemeData(color: hairline),
    appBarTheme: base.appBarTheme.copyWith(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      foregroundColor: ink.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      iconTheme: IconThemeData(color: ink.ink),
      actionsIconTheme: IconThemeData(color: ink.ink),
      titleTextStyle: (base.appBarTheme.titleTextStyle ?? textTheme.titleLarge)
          ?.copyWith(color: ink.ink),
      systemOverlayStyle: isDark
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
    ),
    tabBarTheme: TabBarThemeData(
      labelColor: ink.ink,
      unselectedLabelColor: ink.ink,
      indicatorColor: ink.accent,
      dividerColor: hairline,
      labelStyle: label.copyWith(fontWeight: FontWeight.w700),
      unselectedLabelStyle: label.copyWith(fontWeight: FontWeight.w400),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: softFill,
      labelStyle: label.copyWith(color: ink.ink),
      floatingLabelStyle: label.copyWith(
        color: ink.accent,
        fontWeight: FontWeight.w700,
      ),
      hintStyle: label.copyWith(color: ink.ink.withValues(alpha: 0.8)),
      helperStyle: textTheme.bodySmall,
      errorStyle: textTheme.bodySmall?.copyWith(color: ink.danger),
      prefixIconColor: ink.ink,
      suffixIconColor: ink.ink,
      border: inputBorder(outline),
      enabledBorder: inputBorder(outline),
      focusedBorder: inputBorder(ink.accent, 2),
      errorBorder: inputBorder(ink.danger),
      focusedErrorBorder: inputBorder(ink.danger, 2),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: solid(base.elevatedButtonTheme.style),
    ),
    filledButtonTheme: FilledButtonThemeData(style: solid(null)),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: ink.accent,
        backgroundColor: softFill,
        side: BorderSide(color: ink.accent.withValues(alpha: 0.55)),
        minimumSize: const Size(48, 48),
        shape: rounded(14),
      ).merge(base.outlinedButtonTheme.style),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: ink.accent,
        minimumSize: const Size(48, 48),
      ).merge(base.textButtonTheme.style),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: ink.accent,
      foregroundColor: onAccent,
    ),
    chipTheme: ChipThemeData(
      backgroundColor: softFill,
      selectedColor: tint,
      secondarySelectedColor: tint,
      checkmarkColor: ink.ink,
      deleteIconColor: ink.ink,
      labelStyle: label.copyWith(color: ink.ink),
      secondaryLabelStyle: label.copyWith(color: ink.ink),
      side: BorderSide(color: outline),
      shape: rounded(12),
    ),
    cardTheme: base.cardTheme.copyWith(
      color: glass.withValues(alpha: isDark ? 0.60 : 0.72),
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: rounded(20, Colors.white.withValues(alpha: isDark ? 0.18 : 0.8)),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: sheet,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: textTheme.headlineSmall,
      contentTextStyle: textTheme.bodyMedium,
      shape: rounded(24, hairline),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: sheet,
      modalBackgroundColor: sheet,
      surfaceTintColor: Colors.transparent,
      dragHandleColor: outline,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: sheet,
      surfaceTintColor: Colors.transparent,
      textStyle: label.copyWith(color: ink.ink),
      shape: rounded(14, hairline),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: ink.ink,
      contentTextStyle: label.copyWith(color: glass),
      actionTextColor: isDark ? palette.light.accent : palette.dark.accent,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: sheet,
      surfaceTintColor: Colors.transparent,
      indicatorColor: tint,
      labelTextStyle: WidgetStatePropertyAll(
        textTheme.labelMedium ?? const TextStyle(),
      ),
      iconTheme: WidgetStatePropertyAll(IconThemeData(color: ink.ink)),
    ),
    bottomNavigationBarTheme: BottomNavigationBarThemeData(
      backgroundColor: sheet,
      selectedItemColor: ink.accent,
      unselectedItemColor: ink.ink,
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: ink.accent),
  );
}
