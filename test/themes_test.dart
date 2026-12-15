import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sudoaptku/engine/generator.dart';
import 'package:sudoaptku/engine/model.dart';
import 'package:sudoaptku/game/session.dart';
import 'package:sudoaptku/main.dart';
import 'package:sudoaptku/ui/board.dart';
import 'package:sudoaptku/ui/theme.dart';

void main() {
  test(
    'Preset and extreme colors keep digits, selections and errors legible',
    () {
      for (final pair in [
        ...palettes.values,
        (0, 0),
        (0xffffff, 0xffffff),
        (0x777777, 0x777777),
        (0xff0000, 0xff0000),
      ]) {
        final s = appearance(pair).colorScheme;
        expect(contrast(s.onSurface, s.surface), greaterThanOrEqualTo(4.5));
        expect(contrast(s.primary, s.surface), greaterThanOrEqualTo(4.5));
        expect(contrast(s.onPrimary, s.primary), greaterThanOrEqualTo(4.5));
        for (final fill in [
          s.surface,
          s.primary,
          Color.lerp(s.surface, s.primary, .09)!,
        ]) {
          final red = mistake(fill);
          expect(red.r, greaterThan(red.g));
          expect(contrast(red, fill), greaterThanOrEqualTo(3.2));
        }
      }
    },
  );
  testWidgets('Migrate dark v0.1, preview, cancel, save and reload', (
    tester,
  ) async {
    final puzzle = generate(Mode.killer, Level.easy, 42, attempts: 100)!;
    final old = Session()..start(puzzle);
    old.prefs
      ..dark = true
      ..cleanup = false;
    old.game!.pencil = true;
    old.game!.enter(3, old.prefs);
    final session = Session.load(old.save());
    expect(session.prefs.palette, palettes['Dark']);
    final game = session.game!;
    final before = game.position.encode();
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      Sudoaptku(
        session,
        Library('[]')..puzzles.add(puzzle),
        (_) async {},
        generateAhead: false,
      ),
    );
    Future<void> tap(Finder f) async {
      await tester.tap(f);
      await tester.pumpAndSettle();
    }

    await tap(find.byTooltip('Settings'));
    await tap(find.text('Themes'));
    for (final size in const [
      Size(320, 568),
      Size(568, 320),
      Size(700, 840),
      Size(1280, 720),
    ]) {
      await tester.binding.setSurfaceSize(size);
      await tester.pumpAndSettle();
      expect(find.byType(ThemeSample), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
    await tap(find.text('Reset'));
    await tap(find.byTooltip('Cancel'));
    expect(session.prefs.palette, palettes['Dark']);
    await tap(find.text('Themes'));
    await tap(find.text('Reset'));
    await tester.drag(
      find.byKey(const ValueKey('wheel')),
      const Offset(40, 20),
    );
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      isNot('FFFFFF'),
    );
    await tester.enterText(find.byType(TextField), '#123456');
    await tester.pumpAndSettle();
    expect(
      Theme.of(
        tester.element(find.byType(ThemeSample)),
      ).colorScheme.surface.toARGB32(),
      0xff123456,
    );
    await tap(find.text('Accent'));
    await tester.enterText(find.byType(TextField), 'ABCDEF');
    await tester.pumpAndSettle();
    await tap(find.text('Save'));
    expect(session.game, same(game));
    final restored = Session.load(session.save());
    expect(restored.prefs.palette, (0x123456, 0xabcdef));
    expect(restored.prefs.cleanup, isFalse);
    expect(restored.game!.position.encode(), before);
    expect(restored.game!.undoStack, isNotEmpty);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
