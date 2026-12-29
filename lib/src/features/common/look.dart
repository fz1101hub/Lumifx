import 'package:flutter/material.dart';

import 'lit_pages.dart';

/// How LumiFX looks: a room at night, with one lamp on. Dark blue walls,
/// the warm light of a bulb for what can be touched, and every other colour
/// left to the lights themselves.
abstract final class Look {
  /// The room, and the splash screen before it.
  static const night = Color(0xFF0B1020);

  /// What lies on it, nearer and nearer.
  static const wall = Color(0xFF151C31);
  static const shelf = Color(0xFF1D2540);
  static const lifted = Color(0xFF283252);

  /// The light of a bulb: buttons, what is chosen, what is on.
  static const lamp = Color(0xFFFFCB7D);
  static const onLamp = Color(0xFF2B1900);

  /// Warm white, for words.
  static const paper = Color(0xFFF6F1E7);

  /// Gold first, then every colour: for winners and treasures.
  static const party = [
    Color(0xFFFFC94D),
    Color(0xFFFF6FA8),
    Color(0xFF5CC8FF),
    Color(0xFF7BE88A),
    Color(0xFFB98CFF),
  ];

  /// Titles; the rest is written in [text].
  static const display = 'Gabarito';
  static const text = 'Figtree';

  /// From the foot of a picture into the card that carries it.
  static const fade = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0x00151C31), wall],
    stops: [0, 0.68],
  );

  /// Behind words on a picture.
  static const veil = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0x00151C31), Color(0x99151C31)],
    stops: [0, 0.45],
  );

  /// Over a whole page, from its top corner.
  static const lamplight = RadialGradient(
    center: Alignment(0.75, -1.15),
    radius: 1.25,
    colors: [Color(0x2EFFCB7D), Color(0x12FFA48F), Color(0x00FFA48F)],
    stops: [0, 0.45, 1],
  );

  /// On a card that stands out: lit from its left.
  static const glow = LinearGradient(
    colors: [Color(0x57FFCB7D), Color(0x14FFCB7D)],
  );

  static const cardRadius = 22.0;
  static const tileRadius = 20.0;

  static const _scheme = ColorScheme(
    brightness: Brightness.dark,
    primary: lamp,
    onPrimary: onLamp,
    primaryContainer: Color(0xFF453221),
    onPrimaryContainer: Color(0xFFFFE6BF),
    secondary: Color(0xFFB3C3FF),
    onSecondary: Color(0xFF16224B),
    secondaryContainer: Color(0xFF2B3763),
    onSecondaryContainer: Color(0xFFE0E6FF),
    tertiary: Color(0xFFFFA48F),
    onTertiary: Color(0xFF47130A),
    tertiaryContainer: Color(0xFF3A2838),
    onTertiaryContainer: Color(0xFFFFDDD5),
    error: Color(0xFFFFB4A8),
    onError: Color(0xFF5A110A),
    errorContainer: Color(0xFF6E2620),
    onErrorContainer: Color(0xFFFFDAD4),
    surface: night,
    onSurface: paper,
    onSurfaceVariant: Color(0xFFB8C0DA),
    outline: Color(0xFF66729A),
    outlineVariant: Color(0xFF303A5C),
    inverseSurface: paper,
    onInverseSurface: night,
    inversePrimary: Color(0xFF7A5410),
    surfaceTint: Colors.transparent,
    surfaceDim: Color(0xFF080C19),
    surfaceBright: lifted,
    surfaceContainerLowest: Color(0xFF080C19),
    surfaceContainerLow: Color(0xFF10172A),
    surfaceContainer: wall,
    surfaceContainerHigh: shelf,
    surfaceContainerHighest: lifted,
  );

  /// The theme of the whole app. [fontFallback]: families for the scripts
  /// the two above lack.
  static ThemeData theme({List<String>? fontFallback}) {
    final base = ThemeData(
      colorScheme: _scheme,
      fontFamily: text,
      fontFamilyFallback: fontFallback,
    );
    final plain = _words(base.textTheme);
    // Whole styles, as Theme.of gives them: a button that goes from its own
    // style to one of the page's could not animate between the two.
    final words = Typography.englishLike2021.merge(plain);
    const pill = StadiumBorder();
    const buttonSize = Size(64, 48);
    const buttonPadding = EdgeInsets.symmetric(horizontal: 22);
    final field = OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide.none,
    );
    return base.copyWith(
      textTheme: plain,
      // Each page brings its own: see LitPages.
      scaffoldBackgroundColor: Colors.transparent,
      pageTransitionsTheme: LitPages.theme,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: words.titleLarge?.copyWith(color: paper),
      ),
      cardTheme: CardThemeData(
        color: wall,
        elevation: 0,
        margin: const EdgeInsets.symmetric(vertical: 4),
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(cardRadius),
        ),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: lamp,
        titleTextStyle: words.bodyLarge?.copyWith(
          fontWeight: FontWeight.w600,
          color: paper,
        ),
        subtitleTextStyle:
            words.bodyMedium?.copyWith(color: _scheme.onSurfaceVariant),
      ),
      dividerTheme: DividerThemeData(
        color: _scheme.outlineVariant.withValues(alpha: 0.6),
        thickness: 1,
        space: 1,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: buttonSize,
          padding: buttonPadding,
          shape: pill,
          textStyle: words.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: buttonSize,
          padding: buttonPadding,
          shape: pill,
          foregroundColor: paper,
          iconColor: lamp,
          side: BorderSide(color: _scheme.outline.withValues(alpha: 0.7)),
          textStyle: words.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: buttonSize,
          shape: pill,
          textStyle: words.labelLarge,
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: lamp,
        foregroundColor: onLamp,
        elevation: 0,
        focusElevation: 0,
        hoverElevation: 0,
        highlightElevation: 0,
        shape: pill,
        extendedTextStyle: words.labelLarge,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: shelf,
        selectedColor: _scheme.primaryContainer,
        checkmarkColor: lamp,
        side: const _ChipSide(),
        shape: pill,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
        labelStyle: words.labelLarge?.copyWith(
          fontWeight: FontWeight.w500,
          color: paper,
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          backgroundColor: shelf,
          foregroundColor: paper,
          selectedBackgroundColor: lamp,
          selectedForegroundColor: onLamp,
          side: BorderSide.none,
          textStyle: words.labelLarge,
        ),
      ),
      sliderTheme: SliderThemeData(
        trackHeight: 14,
        activeTrackColor: lamp,
        inactiveTrackColor: lifted,
        thumbColor: paper,
        overlayColor: lamp.withValues(alpha: 0.16),
        trackShape: const RoundedRectSliderTrackShape(),
        thumbShape: const RoundSliderThumbShape(
          enabledThumbRadius: 11,
          elevation: 2,
        ),
        activeTickMarkColor: onLamp.withValues(alpha: 0.4),
        inactiveTickMarkColor: paper.withValues(alpha: 0.4),
        valueIndicatorColor: lifted,
        valueIndicatorTextStyle: words.labelLarge?.copyWith(color: paper),
      ),
      switchTheme: SwitchThemeData(
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
        trackColor: WidgetStateProperty.resolveWith((states) =>
            states.contains(WidgetState.selected)
                ? lamp.withValues(
                    alpha: states.contains(WidgetState.disabled) ? 0.4 : 1)
                : lifted),
        thumbColor: WidgetStateProperty.resolveWith((states) =>
            states.contains(WidgetState.selected)
                ? onLamp
                : _scheme.onSurfaceVariant),
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: shelf,
        border: field,
        enabledBorder: field,
        focusedBorder: field.copyWith(
          borderSide: const BorderSide(color: lamp, width: 2),
        ),
        errorBorder: field.copyWith(
          borderSide: BorderSide(color: _scheme.error),
        ),
        focusedErrorBorder: field.copyWith(
          borderSide: BorderSide(color: _scheme.error, width: 2),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: shelf,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        titleTextStyle: words.headlineSmall?.copyWith(color: paper),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: shelf,
        modalBackgroundColor: shelf,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: lifted,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: lifted,
        contentTextStyle: words.bodyMedium?.copyWith(color: paper),
        actionTextColor: lamp,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      tabBarTheme: TabBarThemeData(
        labelStyle: words.labelLarge,
        unselectedLabelStyle: words.labelLarge,
        dividerColor: Colors.transparent,
      ),
    );
  }

  static TextTheme _words(TextTheme base) {
    TextStyle? title(TextStyle? style, FontWeight weight, double size) =>
        style?.copyWith(
          fontFamily: display,
          fontWeight: weight,
          fontSize: size,
          letterSpacing: -0.2,
          height: 1.15,
        );
    return base.copyWith(
      displayLarge: title(base.displayLarge, FontWeight.w700, 56),
      displayMedium: title(base.displayMedium, FontWeight.w700, 46),
      displaySmall: title(base.displaySmall, FontWeight.w700, 38),
      headlineLarge: title(base.headlineLarge, FontWeight.w700, 34),
      headlineMedium: title(base.headlineMedium, FontWeight.w700, 30),
      headlineSmall: title(base.headlineSmall, FontWeight.w600, 25),
      titleLarge: title(base.titleLarge, FontWeight.w600, 23),
      titleMedium: title(base.titleMedium, FontWeight.w600, 18.5),
      titleSmall: title(base.titleSmall, FontWeight.w600, 15.5),
      bodyLarge: base.bodyLarge?.copyWith(letterSpacing: 0, height: 1.4),
      bodyMedium: base.bodyMedium?.copyWith(letterSpacing: 0, height: 1.4),
      bodySmall: base.bodySmall?.copyWith(
        letterSpacing: 0,
        height: 1.35,
        fontSize: 12.5,
        color: _scheme.onSurfaceVariant,
      ),
      labelLarge: base.labelLarge?.copyWith(
        letterSpacing: 0,
        fontSize: 15,
        fontWeight: FontWeight.w600,
      ),
      labelMedium: base.labelMedium?.copyWith(
        letterSpacing: 0,
        fontSize: 13,
        fontWeight: FontWeight.w500,
        color: _scheme.onSurfaceVariant,
      ),
      labelSmall: base.labelSmall?.copyWith(letterSpacing: 0),
    );
  }
}

/// A ring of light around the chips that are chosen.
class _ChipSide extends WidgetStateBorderSide {
  const _ChipSide();

  @override
  BorderSide? resolve(Set<WidgetState> states) =>
      states.contains(WidgetState.selected) &&
              !states.contains(WidgetState.disabled)
          ? const BorderSide(color: Look.lamp, width: 1.4)
          : BorderSide.none;
}
