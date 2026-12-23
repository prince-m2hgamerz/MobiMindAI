import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:material_ui/material_ui.dart';

/// Semantic colors for the warm, editorial MobiMind design system.
///
/// The palette is intentionally custom (warm paper + terracotta) rather than a
/// copy of any existing product's assets.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.background,
    required this.surface,
    required this.surfaceRaised,
    required this.surfaceAlt,
    required this.ink,
    required this.inkSecondary,
    required this.inkTertiary,
    required this.accent,
    required this.accentStrong,
    required this.onAccent,
    required this.accentSoft,
    required this.border,
    required this.borderStrong,
    required this.userBubble,
    required this.userBubbleText,
    required this.codeBackground,
    required this.codeForeground,
    required this.codeInlineBackground,
    required this.success,
    required this.successSoft,
    required this.danger,
    required this.dangerSoft,
    required this.warning,
    required this.warningSoft,
    required this.scrim,
    required this.skeleton,
    required this.amber,
  });

  final Color background;
  final Color surface;
  final Color surfaceRaised;
  final Color surfaceAlt;
  final Color ink;
  final Color inkSecondary;
  final Color inkTertiary;
  final Color accent;
  final Color accentStrong;
  final Color onAccent;
  final Color accentSoft;
  final Color border;
  final Color borderStrong;
  final Color userBubble;
  final Color userBubbleText;
  final Color codeBackground;
  final Color codeForeground;
  final Color codeInlineBackground;
  final Color success;
  final Color successSoft;
  final Color danger;
  final Color dangerSoft;
  final Color warning;
  final Color warningSoft;
  final Color scrim;
  final Color skeleton;
  final Color amber;

  static const light = AppColors(
    background: Color(0xFFF2F2F7),
    surface: Color(0xFFFFFFFF),
    surfaceRaised: Color(0xFFFFFFFF),
    surfaceAlt: Color(0xFFE9E9EE),
    ink: Color(0xFF111114),
    inkSecondary: Color(0xFF5C5C66),
    inkTertiary: Color(0xFF8E8E98),
    accent: Color(0xFFC65D3B),
    accentStrong: Color(0xFFA64627),
    onAccent: Color(0xFFFFFCF7),
    accentSoft: Color(0xFFF7E4DC),
    border: Color(0xFFDCDCE2),
    borderStrong: Color(0xFFC8C8D0),
    userBubble: Color(0xFFE5E5EC),
    userBubbleText: Color(0xFF111114),
    codeBackground: Color(0xFF16161A),
    codeForeground: Color(0xFFF3F1EC),
    codeInlineBackground: Color(0xFFE6E6EC),
    success: Color(0xFF287D4B),
    successSoft: Color(0xFFDDF0E4),
    danger: Color(0xFFC9342B),
    dangerSoft: Color(0xFFFBE2E0),
    warning: Color(0xFFA06310),
    warningSoft: Color(0xFFF8EED9),
    scrim: Color(0x47111114),
    skeleton: Color(0xFFE6E6EC),
    amber: Color(0xFFE07E5C),
  );

  static const dark = AppColors(
    background: Color(0xFF060608),
    surface: Color(0xFF161619),
    surfaceRaised: Color(0xFF1F1F24),
    surfaceAlt: Color(0xFF24242A),
    ink: Color(0xFFF8F7F4),
    inkSecondary: Color(0xFFA9A9B2),
    inkTertiary: Color(0xFF7B7B85),
    accent: Color(0xFFE07E5C),
    accentStrong: Color(0xFFEE9A7D),
    onAccent: Color(0xFF1A0E0A),
    accentSoft: Color(0xFF35221C),
    border: Color(0xFF2A2A32),
    borderStrong: Color(0xFF3E3E48),
    userBubble: Color(0xFF222228),
    userBubbleText: Color(0xFFF8F7F4),
    codeBackground: Color(0xFF050507),
    codeForeground: Color(0xFFF0EEE9),
    codeInlineBackground: Color(0xFF282830),
    success: Color(0xFF6BC788),
    successSoft: Color(0xFF16291D),
    danger: Color(0xFFFF7A6E),
    dangerSoft: Color(0xFF341C1A),
    warning: Color(0xFFF0BF67),
    warningSoft: Color(0xFF2E2313),
    scrim: Color(0x99000000),
    skeleton: Color(0xFF202026),
    amber: Color(0xFFEFAD6F),
  );

  @override
  AppColors copyWith({
    Color? background,
    Color? surface,
    Color? surfaceRaised,
    Color? surfaceAlt,
    Color? ink,
    Color? inkSecondary,
    Color? inkTertiary,
    Color? accent,
    Color? accentStrong,
    Color? onAccent,
    Color? accentSoft,
    Color? border,
    Color? borderStrong,
    Color? userBubble,
    Color? userBubbleText,
    Color? codeBackground,
    Color? codeForeground,
    Color? codeInlineBackground,
    Color? success,
    Color? successSoft,
    Color? danger,
    Color? dangerSoft,
    Color? warning,
    Color? warningSoft,
    Color? scrim,
    Color? skeleton,
    Color? amber,
  }) {
    return AppColors(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceRaised: surfaceRaised ?? this.surfaceRaised,
      surfaceAlt: surfaceAlt ?? this.surfaceAlt,
      ink: ink ?? this.ink,
      inkSecondary: inkSecondary ?? this.inkSecondary,
      inkTertiary: inkTertiary ?? this.inkTertiary,
      accent: accent ?? this.accent,
      accentStrong: accentStrong ?? this.accentStrong,
      onAccent: onAccent ?? this.onAccent,
      accentSoft: accentSoft ?? this.accentSoft,
      border: border ?? this.border,
      borderStrong: borderStrong ?? this.borderStrong,
      userBubble: userBubble ?? this.userBubble,
      userBubbleText: userBubbleText ?? this.userBubbleText,
      codeBackground: codeBackground ?? this.codeBackground,
      codeForeground: codeForeground ?? this.codeForeground,
      codeInlineBackground: codeInlineBackground ?? this.codeInlineBackground,
      success: success ?? this.success,
      successSoft: successSoft ?? this.successSoft,
      danger: danger ?? this.danger,
      dangerSoft: dangerSoft ?? this.dangerSoft,
      warning: warning ?? this.warning,
      warningSoft: warningSoft ?? this.warningSoft,
      scrim: scrim ?? this.scrim,
      skeleton: skeleton ?? this.skeleton,
      amber: amber ?? this.amber,
    );
  }

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) {
    if (other is! AppColors) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t) ?? a;
    return AppColors(
      background: mix(background, other.background),
      surface: mix(surface, other.surface),
      surfaceRaised: mix(surfaceRaised, other.surfaceRaised),
      surfaceAlt: mix(surfaceAlt, other.surfaceAlt),
      ink: mix(ink, other.ink),
      inkSecondary: mix(inkSecondary, other.inkSecondary),
      inkTertiary: mix(inkTertiary, other.inkTertiary),
      accent: mix(accent, other.accent),
      accentStrong: mix(accentStrong, other.accentStrong),
      onAccent: mix(onAccent, other.onAccent),
      accentSoft: mix(accentSoft, other.accentSoft),
      border: mix(border, other.border),
      borderStrong: mix(borderStrong, other.borderStrong),
      userBubble: mix(userBubble, other.userBubble),
      userBubbleText: mix(userBubbleText, other.userBubbleText),
      codeBackground: mix(codeBackground, other.codeBackground),
      codeForeground: mix(codeForeground, other.codeForeground),
      codeInlineBackground: mix(codeInlineBackground, other.codeInlineBackground),
      success: mix(success, other.success),
      successSoft: mix(successSoft, other.successSoft),
      danger: mix(danger, other.danger),
      dangerSoft: mix(dangerSoft, other.dangerSoft),
      warning: mix(warning, other.warning),
      warningSoft: mix(warningSoft, other.warningSoft),
      scrim: mix(scrim, other.scrim),
      skeleton: mix(skeleton, other.skeleton),
      amber: mix(amber, other.amber),
    );
  }

  static AppColors of(BuildContext context) =>
      Theme.of(context).extension<AppColors>() ?? light;
}

/// Optical Apple iOS 26 Liquid Glass tokens derived from theme brightness.
extension AppGlassTokens on BuildContext {
  bool get _darkGlass => Theme.of(this).brightness == Brightness.dark;

  Color get glassFill => _darkGlass
      ? const Color(0xFF1B1B20).withValues(alpha: 0.78)
      : const Color(0xFFFFFFFF).withValues(alpha: 0.78);

  Color get glassFillStrong => _darkGlass
      ? const Color(0xFF1C1C22).withValues(alpha: 0.88)
      : const Color(0xFFFFFFFF).withValues(alpha: 0.88);

  Color get glassFillSubtle => _darkGlass
      ? const Color(0xFF16161B).withValues(alpha: 0.62)
      : const Color(0xFFFFFFFF).withValues(alpha: 0.64);

  Color get glassRimBright => _darkGlass
      ? const Color(0xFFFFFFFF).withValues(alpha: 0.18)
      : const Color(0xFFFFFFFF).withValues(alpha: 0.96);

  Color get glassRimSubtle => _darkGlass
      ? const Color(0xFFFFFFFF).withValues(alpha: 0.06)
      : const Color(0xFF111114).withValues(alpha: 0.065);

  Color get glassShadow => _darkGlass
      ? const Color(0xFF000000).withValues(alpha: 0.34)
      : const Color(0xFF111114).withValues(alpha: 0.05);

  Color get glassOrbWarm => _darkGlass
      ? const Color(0xFF6B311D).withValues(alpha: 0.32)
      : const Color(0xFFFFD5BF).withValues(alpha: 0.68);

  Color get glassOrbCool => _darkGlass
      ? const Color(0xFF163252).withValues(alpha: 0.30)
      : const Color(0xFFD1E3FB).withValues(alpha: 0.68);

  Color get glassOrbSand => _darkGlass
      ? const Color(0xFF35261D).withValues(alpha: 0.24)
      : const Color(0xFFF3E4CE).withValues(alpha: 0.60);
}

/// Shared spacing scale (4-point grid with an 8-point rhythm).
abstract final class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
  static const double xxxl = 48;

  /// Bottom scroll inset so tab screens always clear the floating glass dock.
  static const double tabBarClearance = 108;
}

/// Shared corner radii (Apple iOS squircle rhythm).
abstract final class AppRadius {
  static const double sm = 11;
  static const double md = 15;
  static const double lg = 22;
  static const double xl = 30;
  static const double pill = 999;
}

class AppTheme {
  const AppTheme._();

  static const String fontSans = 'Inter';
  static const String fontSerif = 'Lora';
  static const String fontMono = 'JetBrainsMono';

  static ThemeData light() => _build(AppColors.light, Brightness.light);
  static ThemeData dark() => _build(AppColors.dark, Brightness.dark);

  static ThemeData _build(AppColors c, Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      fontFamily: fontSans,
    );
    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: c.accent,
      onPrimary: c.onAccent,
      primaryContainer: c.accentSoft,
      onPrimaryContainer: isDark ? c.ink : c.accentStrong,
      secondary: isDark ? const Color(0xFFA9B79D) : const Color(0xFF5E7057),
      onSecondary: isDark ? const Color(0xFF16200F) : const Color(0xFFFFFFFF),
      secondaryContainer: isDark
          ? const Color(0xFF2A3527)
          : const Color(0xFFE3EADB),
      onSecondaryContainer: c.ink,
      tertiary: c.amber,
      onTertiary: const Color(0xFF241505),
      error: c.danger,
      onError: isDark ? const Color(0xFF2B0D07) : const Color(0xFFFFFFFF),
      surface: c.background,
      onSurface: c.ink,
      surfaceContainerLowest: c.background,
      surfaceContainerLow: c.surface,
      surfaceContainer: c.surface,
      surfaceContainerHigh: c.surfaceAlt,
      surfaceContainerHighest: c.surfaceAlt,
      onSurfaceVariant: c.inkSecondary,
      outline: c.borderStrong,
      outlineVariant: c.border,
      shadow: const Color(0xFF000000),
      scrim: c.scrim,
      inverseSurface: c.ink,
      onInverseSurface: c.background,
      inversePrimary: c.accentSoft,
    );

    TextStyle sans(
      double size,
      FontWeight weight, {
      double height = 1.4,
      double? letterSpacing,
      Color? color,
    }) => TextStyle(
      fontFamily: fontSans,
      fontSize: size,
      fontWeight: weight,
      height: height,
      letterSpacing: letterSpacing,
      color: color ?? c.ink,
    );

    TextStyle serif(
      double size, {
      FontWeight weight = FontWeight.w600,
      double height = 1.12,
      double? letterSpacing,
      Color? color,
    }) => TextStyle(
      fontFamily: fontSerif,
      fontSize: size,
      fontWeight: weight,
      height: height,
      letterSpacing: letterSpacing ?? -0.4,
      color: color ?? c.ink,
    );

    final textTheme = base.textTheme
        .apply(
          fontFamily: fontSans,
          bodyColor: c.ink,
          displayColor: c.ink,
        )
        .copyWith(
          displayLarge: serif(44, height: 1.06, letterSpacing: -1.1),
          displayMedium: serif(36, height: 1.1, letterSpacing: -0.9),
          displaySmall: serif(32, height: 1.12, letterSpacing: -0.7),
          headlineLarge: serif(27, height: 1.16, letterSpacing: -0.55),
          headlineMedium: serif(23, height: 1.2, letterSpacing: -0.45),
          headlineSmall: serif(19.5, height: 1.24, letterSpacing: -0.25),
          titleLarge: sans(18, FontWeight.w600, height: 1.28, letterSpacing: -0.25),
          titleMedium: sans(15.5, FontWeight.w600, height: 1.3, letterSpacing: -0.15),
          titleSmall: sans(14, FontWeight.w600, height: 1.3, letterSpacing: -0.1),
          bodyLarge: sans(15.5, FontWeight.w400, height: 1.56),
          bodyMedium: sans(14, FontWeight.w400, height: 1.52),
          bodySmall: sans(
            12.8,
            FontWeight.w400,
            height: 1.44,
            color: c.inkSecondary,
          ),
          labelLarge: sans(14, FontWeight.w600, height: 1.2, letterSpacing: -0.05),
          labelMedium: sans(
            12.5,
            FontWeight.w500,
            height: 1.2,
            letterSpacing: 0.05,
            color: c.inkSecondary,
          ),
          labelSmall: sans(
            11.5,
            FontWeight.w500,
            height: 1.2,
            letterSpacing: 0.25,
            color: c.inkSecondary,
          ),
        );

    final inputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.md),
      borderSide: BorderSide(color: c.border, width: 1),
    );

    return base.copyWith(
      colorScheme: colorScheme,
      scaffoldBackgroundColor: c.background,
      canvasColor: c.background,
      cardColor: c.surface,
      dividerColor: c.border,
      splashColor: c.accent.withValues(alpha: 0.08),
      highlightColor: c.accent.withValues(alpha: 0.04),
      hoverColor: c.accent.withValues(alpha: 0.05),
      textTheme: textTheme,
      extensions: [c],
      iconTheme: IconThemeData(color: c.ink, size: 22),
      appBarTheme: AppBarThemeData(
        backgroundColor: c.background,
        foregroundColor: c.ink,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleSpacing: 20,
        toolbarHeight: 60,
        iconTheme: IconThemeData(color: c.ink, size: 22),
        actionsIconTheme: IconThemeData(color: c.ink, size: 22),
        titleTextStyle: textTheme.titleLarge,
        systemOverlayStyle: _overlayStyle(isDark),
      ),
      cardTheme: CardThemeData(
        color: c.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          side: BorderSide(color: c.border),
        ),
      ),
      dividerTheme: DividerThemeData(color: c.border, thickness: 0.6, space: 1),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: c.surface,
        isDense: true,
        hintStyle: sans(15, FontWeight.w400, color: c.inkTertiary),
        labelStyle: sans(14, FontWeight.w500, color: c.inkSecondary),
        floatingLabelStyle: sans(13, FontWeight.w600, color: c.accentStrong),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        border: inputBorder,
        enabledBorder: inputBorder,
        disabledBorder: inputBorder.copyWith(
          borderSide: BorderSide(color: c.border.withValues(alpha: 0.5)),
        ),
        focusedBorder: inputBorder.copyWith(
          borderSide: BorderSide(color: c.accent, width: 1.5),
        ),
        errorBorder: inputBorder.copyWith(
          borderSide: BorderSide(color: c.danger),
        ),
        focusedErrorBorder: inputBorder.copyWith(
          borderSide: BorderSide(color: c.danger, width: 1.5),
        ),
        errorStyle: sans(12, FontWeight.w500, color: c.danger),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: c.accent,
          foregroundColor: c.onAccent,
          disabledBackgroundColor: c.surfaceAlt,
          disabledForegroundColor: c.inkTertiary,
          minimumSize: const Size(64, 50),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 13),
          textStyle: sans(14.5, FontWeight.w600, height: 1.2, letterSpacing: -0.1),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          elevation: 0,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: c.ink,
          backgroundColor: c.surface,
          disabledForegroundColor: c.inkTertiary,
          minimumSize: const Size(64, 50),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
          textStyle: sans(14.5, FontWeight.w600, height: 1.2, letterSpacing: -0.1),
          side: BorderSide(color: c.borderStrong),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: c.accentStrong,
          textStyle: sans(14, FontWeight.w600, height: 1.2),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          minimumSize: const Size(44, 44),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.sm),
          ),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: c.ink,
          minimumSize: const Size(44, 44),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.sm),
          ),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: c.background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        height: 68,
        indicatorColor: c.accentSoft,
        indicatorShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return sans(
            11,
            selected ? FontWeight.w600 : FontWeight.w500,
            height: 1.15,
            color: selected ? c.ink : c.inkTertiary,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            size: 22,
            color: selected ? c.accentStrong : c.inkTertiary,
          );
        }),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: c.surface,
        selectedColor: c.accentSoft,
        disabledColor: c.surfaceAlt,
        surfaceTintColor: Colors.transparent,
        side: BorderSide(color: c.border),
        showCheckmark: false,
        labelStyle: sans(13, FontWeight.w500, color: c.ink),
        secondaryLabelStyle: sans(13, FontWeight.w600, color: c.accentStrong),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: c.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl),
          side: BorderSide(color: c.border),
        ),
        titleTextStyle: serif(22, color: c.ink),
        contentTextStyle: sans(14.5, FontWeight.w400, height: 1.5),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: c.surface,
        modalBackgroundColor: c.surface,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        dragHandleColor: c.borderStrong,
        elevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: c.ink,
        elevation: 0,
        insetPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        contentTextStyle: sans(14, FontWeight.w500, color: c.background),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: c.accent,
        inactiveTrackColor: c.surfaceAlt,
        thumbColor: c.accent,
        overlayColor: c.accent.withValues(alpha: 0.12),
        trackHeight: 4,
        valueIndicatorColor: c.ink,
        valueIndicatorTextStyle: sans(12, FontWeight.w600, color: c.background),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? c.onAccent
              : c.inkSecondary,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) =>
              states.contains(WidgetState.selected) ? c.accent : c.surfaceAlt,
        ),
        trackOutlineColor: WidgetStateProperty.resolveWith(
          (states) =>
              states.contains(WidgetState.selected) ? c.accent : c.borderStrong,
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: c.accent,
        linearTrackColor: c.surfaceAlt,
        circularTrackColor: c.surfaceAlt,
        linearMinHeight: 4,
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: c.accentStrong,
        unselectedLabelColor: c.inkSecondary,
        indicatorColor: c.accent,
        dividerColor: Colors.transparent,
        labelStyle: sans(13.5, FontWeight.w600),
        unselectedLabelStyle: sans(13.5, FontWeight.w500),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: c.surfaceRaised,
        surfaceTintColor: Colors.transparent,
        elevation: 8,
        shadowColor: Colors.black.withValues(alpha: 0.18),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          side: BorderSide(color: c.border),
        ),
        textStyle: sans(14, FontWeight.w500, color: c.ink),
        labelTextStyle: WidgetStatePropertyAll(
          sans(14, FontWeight.w500, color: c.ink),
        ),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: c.ink,
          borderRadius: BorderRadius.circular(AppRadius.sm),
        ),
        textStyle: sans(12, FontWeight.w500, color: c.background),
        waitDuration: const Duration(milliseconds: 500),
      ),
      scrollbarTheme: ScrollbarThemeData(
        thumbColor: WidgetStatePropertyAll(c.borderStrong),
        radius: const Radius.circular(8),
        thickness: const WidgetStatePropertyAll(5),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: c.inkSecondary,
        textColor: c.ink,
        titleTextStyle: sans(15, FontWeight.w500),
        subtitleTextStyle: sans(13, FontWeight.w400, color: c.inkSecondary),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      ),
    );
  }

  static SystemUiOverlayStyle _overlayStyle(bool isDark) {
    return SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
      statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarIconBrightness: isDark
          ? Brightness.light
          : Brightness.dark,
      systemNavigationBarContrastEnforced: false,
    );
  }

  static SystemUiOverlayStyle overlayFor(Brightness brightness) =>
      _overlayStyle(brightness == Brightness.dark);
}

extension AppThemeContext on BuildContext {
  AppColors get colors => AppColors.of(this);
  TextTheme get texts => Theme.of(this).textTheme;
  ColorScheme get scheme => Theme.of(this).colorScheme;
  bool get isDark => Theme.of(this).brightness == Brightness.dark;

  /// Common max-width constraint that keeps long-form content readable on
  /// tablets and foldables.
  double get contentMaxWidth => 760;
}

/// Adds comfortable horizontal padding aligned to a crisp 20 px phone margin
/// (matching Discover) and scaling gracefully on tablets and foldables.
EdgeInsets pagePadding(BuildContext context, {double vertical = 0}) {
  final width = MediaQuery.sizeOf(context).width;
  final horizontal = width >= 900
      ? 32.0
      : width >= 600
      ? 24.0
      : 20.0;
  return EdgeInsets.symmetric(horizontal: horizontal, vertical: vertical);
}
