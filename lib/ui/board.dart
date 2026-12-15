import 'dart:math';
import 'theme.dart';
import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';
import '../game/game.dart';
import '../engine/model.dart';

class Board extends StatelessWidget {
  final Game game;
  final Preferences prefs;
  final ValueChanged<int> select;
  const Board(this.game, this.prefs, this.select, {super.key});
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return LayoutBuilder(
      builder: (context, bounds) {
        final side = bounds.maxWidth;
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (e) {
            final p = e.localPosition;
            select(
              (p.dy * 9 / side).floor().clamp(0, 8) * 9 +
                  (p.dx * 9 / side).floor().clamp(0, 8),
            );
          },
          child: RepaintBoundary(
            child: CustomPaint(
              size: Size.square(side),
              painter: _Grid(game, prefs, scheme, select),
            ),
          ),
        );
      },
    );
  }
}

class _Grid extends CustomPainter {
  final Game g;
  final Preferences prefs;
  final ColorScheme scheme;
  final int span;
  final ValueChanged<int> select;
  _Grid(this.g, this.prefs, this.scheme, this.select, {this.span = 9});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width / span;
    final fg = scheme.onSurface, bg = scheme.surface;
    final peer = Color.lerp(bg, scheme.secondary, .09)!;
    final matching = Color.lerp(bg, scheme.secondary, .27)!;
    final thin = readable(Color.lerp(bg, fg, .46)!, bg, 3);
    final selected = g.selected;
    final selectedDigit = g.values[selected];
    final issues = prefs.conflicts ? g.conflicts : <int>{};
    final brush = Paint();
    void text(
      String label,
      Offset center,
      double font,
      Color color,
      FontWeight weight,
    ) {
      final t = TextPainter(
        text: TextSpan(
          text: label,
          style: TextStyle(
            fontSize: font,
            height: 1,
            fontWeight: weight,
            color: color,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      t.paint(canvas, center - Offset(t.width / 2, t.height / 2));
      t.dispose();
    }

    for (final i in cells) {
      if (i % 9 >= span || i ~/ 9 >= span) continue;
      final r = Rect.fromLTWH(i % 9 * w, i ~/ 9 * w, w, w);
      final d = g.values[i];
      final clue = g.puzzle.clues[i] != 0;
      final active = i == selected;
      final match = prefs.matching && d != 0 && d == selectedDigit;
      final related = prefs.highlight && peers[selected].contains(i);
      final cage = g.puzzle.at[i];

      final wrong = g.incorrect(i, prefs);
      final flagged = wrong || issues.contains(i);

      final fill = active
          ? scheme.primary
          : match && !flagged
          ? matching
          : related
          ? peer
          : bg;
      final ink = active
          ? scheme.onPrimary
          : fill == bg
          ? fg
          : readable(fg, fill);
      final warning = flagged && fill != bg
          ? mistake(fill, bg, scheme.primary)
          : scheme.error;
      canvas.drawRect(r, brush..color = fill);
      if (active && contrast(fill, bg) < 3) {
        canvas.drawRect(
          r.deflate(w * .043),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = w * .05
            ..color = ink,
        );
      }
      if (cage != null) {
        final line = Paint()
          ..color = ink
          ..strokeWidth = max(.9, w * .018);
        final edge = r.deflate(w * .075);
        void dash(Offset a, Offset b) {
          for (int s = 0; s < 6; s++) {
            canvas.drawLine(
              Offset.lerp(a, b, s / 6)!,
              Offset.lerp(a, b, (s + .65) / 6)!,
              line,
            );
          }
        }

        if (!cage.members.contains(i - 9)) dash(edge.topLeft, edge.topRight);
        if (!cage.members.contains(i + 9))
          dash(edge.bottomLeft, edge.bottomRight);
        if (i % 9 == 0 || !cage.members.contains(i - 1))
          dash(edge.topLeft, edge.bottomLeft);
        if (i % 9 == 8 || !cage.members.contains(i + 1))
          dash(edge.topRight, edge.bottomRight);
        if (cage.members.first == i) {
          final width = cage.target >= 10 ? 0.31 : .21;
          canvas.drawRect(
            Rect.fromLTWH(
              r.left + w * .04,
              r.top + w * .035,
              w * width,
              w * .235,
            ),
            brush..color = fill,
          );
          text(
            '${cage.target}',
            r.topLeft + Offset(w * (.04 + width / 2), w * .153),
            w * .216,
            ink,
            FontWeight.w700,
          );
        }
      }
      if (d != 0) {
        final digitColor = clue || active
            ? ink
            : readable(Color.lerp(ink, fill, .23)!, fill);
        text(
          '$d',
          r.center + Offset(0, cage == null ? 0 : w * .065),
          w * (cage == null ? 0.64 : .52),
          !clue && flagged ? warning : digitColor,
          clue ? FontWeight.w700 : FontWeight.w400,
        );
      } else {
        for (final note in digits[g.notes[i]]) {
          final x = ((note - 1) % 3 + 0.5) / 3, y = ((note - 1) ~/ 3 + 0.5) / 3;
          final cramped = cage != null;
          final pos =
              r.topLeft +
              Offset(
                w * (cramped ? 0.09 + .82 * x : x),
                w * (cramped ? 0.255 + .66 * y : y),
              );
          final highlight = prefs.matching && selectedDigit == note;
          if (highlight)
            canvas.drawCircle(
              pos,
              w * (cramped ? 0.112 : .148),
              brush..color = ink,
            );
          text(
            '$note',
            pos,
            w * (cramped ? 0.222 : .265),
            highlight ? fill : ink,
            FontWeight.w500,
          );
        }
      }
      if (flagged) {
        final path = Path()
          ..moveTo(r.right - w * .28, r.top)
          ..lineTo(r.right, r.top)
          ..lineTo(r.right, r.top + w * .28)
          ..close();
        canvas.drawPath(path, brush..color = warning);
        canvas.drawLine(
          r.bottomLeft + Offset(w * .23, -w * .12),
          r.bottomRight - Offset(w * .23, w * .12),
          Paint()
            ..color = warning
            ..strokeWidth = w * .055,
        );
      }
    }
    for (int i = 0; i <= span; i++) {
      final thick = i % 3 == 0;
      final stroke = i == 0 || i == span
          ? 3.0
          : thick
          ? 2.1
          : 0.8;
      final x = (i * w).clamp(stroke / 2, size.width - stroke / 2);
      final pen = Paint()
        ..color = thick ? fg : thin
        ..strokeWidth = stroke;
      canvas.drawLine(Offset(0, x), Offset(size.width, x), pen);
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), pen);
    }
  }

  @override
  SemanticsBuilderCallback get semanticsBuilder => (size) {
    if (span != 9) return [];
    final w = size.width / span;
    return [
      for (final i in cells)
        CustomPainterSemantics(
          rect: Rect.fromLTWH(i % 9 * w, i ~/ 9 * w, w, w),
          properties: SemanticsProperties(
            label:
                '${g.location(i)}, ${g.values[i] == 0 ? 'empty' : g.values[i]}${g.puzzle.clues[i] != 0 ? ', given' : ''}${g.puzzle.at[i] == null ? '' : ', cage ${g.puzzle.at[i]!.target}'}${g.notes[i] == 0 ? '' : ', notes ${digits[g.notes[i]].join(' ')}'}',
            hint: g.incorrect(i, prefs) ? 'Incorrect entry' : null,
            selected: i == g.selected,
            textDirection: TextDirection.ltr,
            onTap: () => select(i),
          ),
        ),
    ];
  };
  @override
  bool shouldRepaint(_Grid oldDelegate) => true;
}

// Paint one box using the same digit, note and cage geometry as a live game.
class ThemeSample extends StatelessWidget {
  const ThemeSample({super.key});
  static final sample = buildSample();
  static Game buildSample() {
    final answer = [
      for (final i in cells) (i % 9 + i ~/ 9 * 3 + i ~/ 27) % 9 + 1,
    ];
    final cages = <Cage>[];
    for (int i = 0; i < 81; i += 3) {
      final group = [i, i + 1, i + 2];
      cages.add(
        Cage(group.map((n) => answer[n]).reduce((a, b) => a + b), group),
      );
    }
    final game = Game(
      Puzzle(
        List.filled(81, 0)
          ..[0] = 1
          ..[20] = 9,
        answer,
        cages,
        Level.easy,
        0,
      ),
    );
    game.selected = 10;
    game.values[10] = 5;
    game.values[2] = 3;
    game.values[11] = 7; // Deliberate error in the sample only.
    game.notes[19] = bit(6) | bit(8);
    return game;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ColoredBox(
      color: scheme.surface,
      child: FittedBox(
        fit: BoxFit.contain,
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              CustomPaint(
                size: const Size.square(144),
                painter: _Grid(sample, Preferences(), scheme, (_) {}, span: 3),
              ),
              const SizedBox(width: 12),
              for (int n = 1; n <= 3; n++)
                Container(
                  width: 40,
                  height: 54,
                  alignment: Alignment.center,
                  margin: const EdgeInsets.symmetric(horizontal: 2),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(7),
                  ),
                  child: Text(
                    '$n',
                    style: TextStyle(
                      fontSize: 26,
                      color: readable(
                        scheme.onSurface,
                        scheme.surfaceContainerHighest,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
