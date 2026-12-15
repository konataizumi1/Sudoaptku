import 'package:material_ui/material_ui.dart';
import '../engine/model.dart';

extension Display on Enum {
  String get title => name[0].toUpperCase() + name.substring(1);
}

String description(Puzzle p) => '${p.mode.title}  ·  ${p.level.title}';

const palettes = {
  'Original': (0xffffff, 0x171717),
  'Dark': (0x191919, 0xf6f6f6),
  'Lavender': (0xf3effa, 0x654e92),
  'Pastel pink': (0xffeff3, 0x994964),
  'Sage green': (0xeff4eb, 0x406549),
  'Ocean blue': (0xeaf5fa, 0x216181),
  'Warm paper': (0xf9f1df, 0x795437),
  'Midnight blue': (0x101d32, 0x91c3ee),
  'Rose': (0x301f29, 0xf2a5b1),
};
Color rgb(int value) => Color(0xff000000 | value);
double contrast(Color a, Color b) {
  final ratio = (a.computeLuminance() + .05) / (b.computeLuminance() + .05);
  return ratio < 1 ? 1 / ratio : ratio;
}

Color foreground(Color fill) =>
    fill.computeLuminance() > .179 ? Colors.black : Colors.white;

Color readable(Color wanted, Color fill, [double minimum = 4.5]) {
  final end = foreground(fill);
  for (int i = 0; i < 20; i++) {
    final candidate = Color.lerp(wanted, end, i / 20)!;
    if (contrast(candidate, fill) >= minimum) return candidate;
  }
  return end;
}

// Keep a single warning hue across the board, adapting its lightness
// to the actual cell (including peer highlights and the selection).
Color mistake(Color fill, Color background, Color accent) {
  final colors = [HSVColor.fromColor(background), HSVColor.fromColor(accent)];
  double separation(double hue) {
    double nearest = 180;
    for (final color in colors) {
      if (color.saturation < .16 || color.value < .1) continue;
      final distance = ((color.hue - hue + 540) % 360 - 180).abs();
      if (distance < nearest) nearest = distance;
    }
    return nearest;
  }

  final lightInk = foreground(fill) == Colors.white;
  if (separation(0) >= 48) {
    return readable(
      lightInk ? const Color(0xffff9191) : const Color(0xffa00010),
      fill,
      3.5,
    );
  }
  const alternatives = [210.0, 165.0, 275.0, 55.0];
  final hue = alternatives.reduce(
    (a, b) => separation(a) >= separation(b) ? a : b,
  );
  final warning = HSVColor.fromAHSV(
    1,
    hue,
    lightInk ? .61 : 1,
    lightInk ? 1 : .68,
  );
  return readable(warning.toColor(), fill, 3.5);
}

ThemeData appearance((int, int) palette) {
  final bg = rgb(palette.$1), accent = rgb(palette.$2);
  final dark = foreground(bg) == Colors.white;
  final ink = readable(
    dark ? const Color(0xfff6f6f6) : const Color(0xff171717),
    bg,
  );
  // Keep both user-selected fills exact. Only adapt ink and derived surfaces.
  final accentInk = readable(accent, bg);
  final edge = contrast(accent, bg) < 3
      ? BorderSide(color: ink, width: 2)
      : BorderSide.none;
  final tone = Color.lerp(bg, accentInk, dark ? .12 : .07)!;
  final scheme =
      ColorScheme.fromSeed(
        seedColor: ink,
        brightness: dark ? Brightness.dark : Brightness.light,
        dynamicSchemeVariant: DynamicSchemeVariant.monochrome,
      ).copyWith(
        primary: accent,
        secondary: accentInk,
        error: mistake(bg, bg, accent),
        onSurfaceVariant: ink,
        onPrimary: readable(bg, accent),
        surface: bg,
        onSurface: ink,
        surfaceContainerHighest: tone,
        surfaceTint: Colors.transparent,
      );
  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(8));
  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: bg,
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: accentInk),
    ),
    sliderTheme: SliderThemeData(activeTrackColor: accent, thumbColor: accent),
    inputDecorationTheme: InputDecorationThemeData(
      floatingLabelStyle: TextStyle(color: accentInk),
      focusedBorder: UnderlineInputBorder(
        borderSide: BorderSide(color: accentInk, width: 2),
      ),
    ),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: accentInk,
      selectionHandleColor: accentInk,
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: accent,
      circularTrackColor: ink,
    ),
    switchTheme: SwitchThemeData(
      trackColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected) ? accent : null,
      ),
      trackOutlineColor: WidgetStateProperty.resolveWith(
        (states) =>
            states.contains(WidgetState.selected) && edge != BorderSide.none
            ? ink
            : null,
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: accent,
        foregroundColor: scheme.onPrimary,
        surfaceTintColor: Colors.transparent,
        side: edge,
        shape: shape,
        minimumSize: const Size(0, 46),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: accentInk,
        shape: shape,
        minimumSize: const Size(0, 46),
      ),
    ),
    dialogTheme: DialogThemeData(shape: shape, backgroundColor: bg),
    tooltipTheme: const TooltipThemeData(
      waitDuration: Duration(milliseconds: 450),
    ),
  );
}
