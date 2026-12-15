import 'dart:math';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import '../game/game.dart';
import 'theme.dart';

class Controls extends StatelessWidget {
  final Game game;
  final bool wide, viewer;
  final ValueChanged<int> input;
  final ValueChanged<String> action;
  const Controls(
    this.game,
    this.wide,
    this.viewer,
    this.input,
    this.action, {
    super.key,
  });
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final buttons = <(String, IconData, bool)>[
      ('Undo', Icons.undo_rounded, game.undoStack.isNotEmpty),
      ('Redo', Icons.redo_rounded, game.redoStack.isNotEmpty),
      ('Erase', Icons.backspace_outlined, true),
      ('Notes', game.pencil ? Icons.edit : Icons.edit_outlined, true),
      ('Hint', Icons.lightbulb_outline, true),
      if (viewer) ('Sums', Icons.calculate_outlined, true),
    ];
    Widget tool((String, IconData, bool) b) {
      final active = b.$1 == 'Notes' && game.pencil;
      return Expanded(
        child: Material(
          color: active ? scheme.primary : Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(7),
            side: active && contrast(scheme.primary, scheme.surface) < 3
                ? BorderSide(color: scheme.onPrimary, width: 2)
                : BorderSide.none,
          ),
          child: InkWell(
            onTap: b.$3 ? () => action(b.$1) : null,
            borderRadius: BorderRadius.circular(7),
            child: Opacity(
              opacity: b.$3 ? 1 : 0.38,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 3,
                    vertical: 4,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        b.$2,
                        size: 24,
                        color: active ? scheme.onPrimary : scheme.secondary,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        b.$1,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: active ? scheme.onPrimary : scheme.secondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    Widget number(int d) {
      final n = max(0, 9 - game.values.where((v) => v == d).length);
      return Expanded(
        child: Padding(
          padding: EdgeInsets.all(wide ? 3 : 1.5),
          child: Material(
            color: scheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(7),
            child: InkWell(
              borderRadius: BorderRadius.circular(7),
              onTap: () => input(d),
              child: Center(
                child: Opacity(
                  opacity: n == 0 ? 0.36 : 1,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '$d',
                          style: TextStyle(
                            color: readable(
                              scheme.onSurface,
                              scheme.surfaceContainerHighest,
                            ),
                            fontSize: wide ? 34 : 28,
                            height: 1.15,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        Text(
                          '$n',
                          style: TextStyle(
                            color: readable(
                              scheme.onSurface,
                              scheme.surfaceContainerHighest,
                            ),
                            fontSize: 12,
                            height: 1.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: 54,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: buttons.map(tool).toList(),
          ),
        ),
        const SizedBox(height: 8),
        for (int r = 0; r < (wide ? 3 : 1); r++)
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (int j = 1; j <= (wide ? 3 : 9); j++) number(3 * r + j),
              ],
            ),
          ),
      ],
    );
  }
}

KeyEventResult handleKey(
  KeyEvent event,
  Game game,
  ValueChanged<int> input,
  ValueChanged<int> select,
  ValueChanged<String> action,
) {
  if (event is KeyUpEvent) return KeyEventResult.ignored;
  final k = event.logicalKey;
  final keyboard = HardwareKeyboard.instance;
  final ctrl = keyboard.isControlPressed || keyboard.isMetaPressed;
  final moves = {
    LogicalKeyboardKey.arrowLeft: -1,
    LogicalKeyboardKey.arrowRight: 1,
    LogicalKeyboardKey.arrowUp: -9,
    LogicalKeyboardKey.arrowDown: 9,
  };
  final delta = moves[k];
  if (delta != null) {
    final to = game.selected + delta;
    if (to >= 0 &&
        to < 81 &&
        (delta.abs() == 9 || to ~/ 9 == game.selected ~/ 9))
      select(to);
  } else if (event is KeyRepeatEvent) {
    return KeyEventResult.ignored;
  } else if (ctrl && k == LogicalKeyboardKey.keyZ) {
    action(keyboard.isShiftPressed ? 'Redo' : 'Undo');
  } else if (ctrl && k == LogicalKeyboardKey.keyY) {
    action('Redo');
  } else if (k == LogicalKeyboardKey.keyN && !ctrl) {
    action('Notes');
  } else if (k == LogicalKeyboardKey.delete ||
      k == LogicalKeyboardKey.backspace) {
    input(0);
  } else if (k == LogicalKeyboardKey.keyP) {
    action('Pause');
  } else {
    final d = int.tryParse(event.character ?? k.keyLabel);
    if (d == null || ctrl) return KeyEventResult.ignored;
    input(d);
  }
  return KeyEventResult.handled;
}
