import 'dart:math';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'board.dart';
import 'theme.dart';

String paletteName((int, int) pair) =>
    palettes.entries.where((e) => e.value == pair).firstOrNull?.key ?? 'Custom';
String hex(int value) => value.toRadixString(16).padLeft(6, '0').toUpperCase();

class Themes extends StatefulWidget {
  final (int, int) initial;
  const Themes(this.initial, {super.key});
  @override
  State<Themes> createState() => _ThemesState();
}

class _ThemesState extends State<Themes> {
  late var pair = widget.initial;
  bool accent = false;
  int get current => accent ? pair.$2 : pair.$1;
  late HSVColor hsv = HSVColor.fromColor(rgb(current));
  late final field = TextEditingController(text: hex(current));
  bool get valid => RegExp(r'^#?[a-fA-F0-9]{6}$').hasMatch(field.text);
  @override
  void dispose() {
    field.dispose();
    super.dispose();
  }

  void sync() {
    hsv = HSVColor.fromColor(rgb(current));
    field.text = hex(current);
  }

  void select((int, int) next) => setState(() {
    pair = next;
    sync();
  });
  void update(HSVColor next, {bool typing = false}) => setState(() {
    hsv = next;
    final value = next.toColor().toARGB32() & 0xffffff;
    pair = accent ? (pair.$1, value) : (value, pair.$2);
    if (!typing) field.text = hex(value);
  });
  Widget tab(bool editAccent, ColorScheme scheme) {
    final color = rgb(editAccent ? pair.$2 : pair.$1);
    return ChoiceChip(
      label: Text(editAccent ? 'Accent' : 'Background'),
      selected: accent == editAccent,
      selectedColor: scheme.primary,
      labelStyle: TextStyle(
        color: accent == editAccent
            ? scheme.onPrimary
            : Theme.of(context).colorScheme.onSurface,
      ),
      showCheckmark: false,
      avatar: dot(color),
      onSelected: (_) => setState(() {
        accent = editAccent;
        sync();
      }),
    );
  }

  Widget dot(Color color) => Container(
    width: 22,
    height: 22,
    decoration: BoxDecoration(
      color: color,
      shape: BoxShape.circle,
      border: Border.all(color: Theme.of(context).colorScheme.outline),
    ),
  );
  @override
  Widget build(BuildContext context) {
    final theme = appearance(pair);
    final preview = Theme(data: theme, child: const ThemeSample());
    final editor = ListView(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      children: [
        DropdownButton<(int, int)>(
          isExpanded: true,
          hint: const Text('Custom'),
          value: palettes.containsValue(pair) ? pair : null,
          items: [
            for (final entry in palettes.entries)
              DropdownMenuItem(
                value: entry.value,
                child: Row(
                  children: [
                    dot(rgb(entry.value.$1)),
                    dot(rgb(entry.value.$2)),
                    const SizedBox(width: 12),
                    Text(entry.key),
                  ],
                ),
              ),
          ],
          onChanged: (v) {
            if (v != null) select(v);
          },
        ),
        Wrap(
          spacing: 6,
          alignment: WrapAlignment.center,
          children: [
            tab(false, theme.colorScheme),
            tab(true, theme.colorScheme),
          ],
        ),
        Wrap(
          alignment: WrapAlignment.center,
          children: [
            for (final value in palettes.values.map(
              (p) => accent ? p.$2 : p.$1,
            ))
              IconButton(
                tooltip: '#${hex(value)}',
                icon: dot(rgb(value)),
                onPressed: () =>
                    select(accent ? (pair.$1, value) : (value, pair.$2)),
              ),
          ],
        ),
        Center(
          child: SizedBox.square(
            key: const ValueKey('wheel'),
            dimension: 184,
            child: LayoutBuilder(
              builder: (_, bounds) {
                final center = bounds.biggest.center(Offset.zero);
                void pick(Offset point) {
                  final delta = point - center;
                  update(
                    hsv
                        .withHue((delta.direction * 180 / pi + 360) % 360)
                        .withSaturation(min(1, delta.distance / center.dx)),
                  );
                }

                return MouseRegion(
                  cursor: SystemMouseCursors.precise,
                  child: RawGestureDetector(
                    gestures: {
                      EagerGestureRecognizer:
                          GestureRecognizerFactoryWithHandlers<
                            EagerGestureRecognizer
                          >(EagerGestureRecognizer.new, (_) {}),
                    },
                    child: Listener(
                      behavior: HitTestBehavior.opaque,
                      onPointerDown: (e) => pick(e.localPosition),
                      onPointerMove: (e) => pick(e.localPosition),
                      child: CustomPaint(painter: _Wheel(hsv)),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        Row(
          children: [
            const Text('Brightness'),
            Expanded(
              child: Slider(
                activeColor: theme.colorScheme.primary,
                thumbColor: theme.colorScheme.primary,
                inactiveColor: readable(
                  Theme.of(context).colorScheme.surfaceContainerHighest,
                  theme.colorScheme.primary,
                  3,
                ),
                value: hsv.value,
                onChanged: (v) => update(hsv.withValue(v)),
              ),
            ),
          ],
        ),
        Row(
          children: [
            dot(rgb(current)),
            const SizedBox(width: 12),
            Expanded(
              child: TextField(
                controller: field,
                autocorrect: false,
                inputFormatters: [LengthLimitingTextInputFormatter(7)],
                decoration: InputDecoration(
                  labelText: 'Hex color',
                  errorText: valid ? null : 'Use six digits, e.g. #8063AE',
                ),
                onChanged: (s) {
                  if (valid) {
                    update(
                      HSVColor.fromColor(
                        rgb(int.parse(s.replaceFirst('#', ''), radix: 16)),
                      ),
                      typing: true,
                    );
                  } else {
                    setState(() {});
                  }
                },
              ),
            ),
          ],
        ),
      ],
    );
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Cancel',
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Themes'),
        actions: [
          TextButton(
            onPressed: () => select(palettes['Original']!),
            child: const Text('Reset'),
          ),
          TextButton(
            onPressed: valid ? () => Navigator.pop(context, pair) : null,
            child: const Text('Save'),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 840),
            child: LayoutBuilder(
              builder: (_, bounds) {
                if (bounds.maxWidth >= 680 ||
                    bounds.maxWidth > bounds.maxHeight &&
                        bounds.maxWidth >= 480) {
                  return Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: Center(
                          child: SizedBox(
                            width: double.infinity,
                            child: preview,
                          ),
                        ),
                      ),
                      Expanded(flex: 3, child: editor),
                    ],
                  );
                }
                return Column(
                  children: [
                    SizedBox(
                      width: double.infinity,
                      height: min(160, bounds.maxHeight * .26),
                      child: preview,
                    ),
                    Expanded(child: editor),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _Wheel extends CustomPainter {
  final HSVColor color;
  _Wheel(this.color);
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final center = rect.center, r = center.dx;
    final paint = Paint()
      ..shader = SweepGradient(
        colors: [
          for (int i = 0; i <= 6; i++)
            HSVColor.fromAHSV(1, i * 60.0, 1, color.value).toColor(),
        ],
      ).createShader(rect);
    canvas.drawCircle(center, r, paint);
    final gray = color.withSaturation(0);
    paint.shader = RadialGradient(
      colors: [gray.toColor(), gray.withAlpha(0).toColor()],
    ).createShader(rect);
    canvas.drawCircle(center, r, paint);
    final p =
        center +
        Offset.fromDirection(color.hue * pi / 180, r * color.saturation);
    paint
      ..shader = null
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawCircle(p, 8, paint..color = Colors.black);
    canvas.drawCircle(p, 6, paint..color = Colors.white);
  }

  @override
  bool shouldRepaint(_Wheel oldDelegate) => oldDelegate.color != color;
}
