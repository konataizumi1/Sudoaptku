import 'package:material_ui/material_ui.dart';
import '../engine/model.dart';

extension Display on Enum {
  String get title => name[0].toUpperCase() + name.substring(1);
}

String description(Puzzle p) => '${p.mode.title}  ·  ${p.level.title}';

ThemeData appearance(bool dark) {
  final ink = dark ? const Color(0xfff6f6f6) : const Color(0xff171717);
  final bg = dark ? const Color(0xff191919) : Colors.white;
  final tone = dark ? const Color(0xff333333) : const Color(0xffefefef);
  final scheme =
      ColorScheme.fromSeed(
        seedColor: ink,
        brightness: dark ? Brightness.dark : Brightness.light,
        dynamicSchemeVariant: DynamicSchemeVariant.monochrome,
      ).copyWith(
        primary: ink,
        onPrimary: bg,
        surface: bg,
        onSurface: ink,
        surfaceContainerHighest: tone,
        surfaceTint: Colors.transparent,
      );
  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(8));
  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: bg,
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        shape: shape,
        minimumSize: const Size(0, 46),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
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
