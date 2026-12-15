import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:sudoaptku/main.dart';
import 'package:sudoaptku/engine/generator.dart';
import 'package:sudoaptku/game/session.dart';
import 'package:sudoaptku/engine/model.dart';
import 'package:sudoaptku/ui/board.dart';

void main() {
  for (final mode in Mode.values) {
    testWidgets('Responsive board, notes, undo, pause and controls: $mode', (
      tester,
    ) async {
      final puzzle = generate(mode, Level.easy, 42, attempts: 100)!;
      final s = Session()..start(puzzle);
      s.prefs.colors = (0xffffff, 0xff0000);
      final lib = Library('[]')..puzzles.add(puzzle);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        Sudoaptku(s, lib, (_) async {}, generateAhead: false),
      );
      for (final size in const [
        Size(320, 568),
        Size(390, 844),
        Size(700, 840),
        Size(568, 320),
        Size(850, 380),
        Size(1280, 720),
        Size(1024, 1366),
      ]) {
        await tester.binding.setSurfaceSize(size);
        await tester.pump();
        final board = tester.getSize(find.byType(Board));
        expect(board.height, board.width);
        expect(board.width, greaterThan(250));
        expect(tester.takeException(), isNull);
      }
      await tester.tap(find.text('Notes'));
      await tester.pump();
      expect(s.game!.pencil, isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.digit3, character: '3');
      await tester.pump();
      expect(s.game!.notes[s.game!.selected], bit(3));
      await tester.tap(find.text('Undo'));
      await tester.pump();
      expect(s.game!.notes[s.game!.selected], 0);
      await tester.tap(find.byTooltip('Pause'));
      await tester.pump();
      expect(find.byType(Board), findsNothing);
      await tester.tap(find.text('Resume'));
      await tester.pump();
      expect(find.byType(Board), findsOneWidget);
      await tester.tap(find.text('New game'));
      await tester.pumpAndSettle();
      expect(find.text('Expert'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.textContaining('0/3'), findsOneWidget);
      await tester.tap(find.text('Notes'));
      await tester.pump();
      final wrong = puzzle.solution[s.game!.selected] % 9 + 1;
      for (int n = 1; n <= 3; n++) {
        await tester.sendKeyEvent(
          LogicalKeyboardKey.digit3,
          character: '$wrong',
        );
        await tester.pump();
        expect(find.textContaining('$n/3'), findsOneWidget);
        if (n < 3) {
          final grid = find
              .descendant(
                of: find.byType(Board),
                matching: find.byType(CustomPaint),
              )
              .first;
          expect(
            grid,
            paints
              ..something(
                (method, args) =>
                    method == #drawPath &&
                    (args.last as Paint).color.b > (args.last as Paint).color.r,
              )
              ..something(
                (method, args) =>
                    method == #drawLine &&
                    (args.last as Paint).color.b > (args.last as Paint).color.r,
              ),
          );
          await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
          await tester.pump();
        }
      }
      expect(find.text('Game over'), findsOneWidget);
      expect(find.text('Restart'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
