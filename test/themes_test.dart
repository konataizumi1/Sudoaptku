import 'dart:io';
import 'package:sudoaptku/release.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sudoaptku/engine/generator.dart';
import 'package:sudoaptku/engine/model.dart';
import 'package:sudoaptku/game/session.dart';
import 'package:sudoaptku/main.dart';
import 'package:sudoaptku/ui/board.dart';
import 'package:sudoaptku/ui/theme.dart';

void main() {
  test('Settings version matches the packaged version', () {
    expect(
      File('pubspec.yaml').readAsLinesSync(),
      contains(startsWith('version: $releaseVersion+')),
    );
    expect(releaseCodename, 'Bachi');
  });
  test(
    'Preset and extreme colors keep digits, selections and errors legible',
    () {
      for (final pair in [
        ...palettes.values,
        (0xffffff, 0xf632e0),
        (0x191919, 0xf632e0),
        (0xffffff, 0xff0000),
        (0xffbbbb, 0x0000ff),
        (0x0000ff, 0xff0000),
        (0xffffff, 0x00ff00),
        (0x101010, 0x00ff00),
        (0xf9f8ee, 0x92a69a),
        (0x010101, 0xfefefe),
        (0, 0),
        (0xffffff, 0xffffff),
        (0x777777, 0x777777),
        (0xff0000, 0xff0000),
      ]) {
        final s = appearance(pair).colorScheme;
        expect(contrast(s.onSurface, s.surface), greaterThanOrEqualTo(4.5));
        expect(s.surface.toARGB32(), 0xff000000 | pair.$1);
        expect(s.primary.toARGB32(), 0xff000000 | pair.$2);
        expect(contrast(s.secondary, s.surface), greaterThanOrEqualTo(4.5));
        expect(contrast(s.onPrimary, s.primary), greaterThanOrEqualTo(4.5));
        for (final fill in [
          s.surface,
          s.primary,
          Color.lerp(s.surface, s.secondary, .09)!,
        ]) {
          final warning = mistake(fill, s.surface, s.primary);
          if (pair == palettes['Original'] || pair == palettes['Dark']) {
            expect(warning.r, greaterThan(warning.g));
          }
          if (pair.$2 == 0xff0000 || pair.$1 == 0xffbbbb) {
            expect(HSVColor.fromColor(warning).hue, inInclusiveRange(48, 312));
          }
          expect(warning, isNot(s.primary));
          expect(warning, isNot(s.onSurface));
          expect(contrast(warning, fill), greaterThanOrEqualTo(3.5));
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
    expect(find.text('Sudoaptku v0.2.1'), findsOneWidget);
    expect(find.text('Bachi'), findsOneWidget);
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
    await tester.enterText(find.byType(TextField), '#FFFFFF');
    await tester.pumpAndSettle();
    expect(
      Theme.of(
        tester.element(find.byType(ThemeSample)),
      ).colorScheme.surface.toARGB32(),
      0xffffffff,
    );
    await tap(find.text('Accent'));
    await tester.enterText(find.byType(TextField), '#F632E0');
    await tester.pumpAndSettle();
    void expectExactSelection(Type parent) {
      final grid = find
          .descendant(
            of: find.byType(parent),
            matching: find.byType(CustomPaint),
          )
          .first;
      expect(
        grid,
        paints..something(
          (method, args) =>
              method == #drawRect &&
              (args.last as Paint).color.toARGB32() == 0xfff632e0,
        ),
      );
    }

    expectExactSelection(ThemeSample);
    expect(
      tester.widget<Slider>(find.byType(Slider)).activeColor?.toARGB32(),
      0xfff632e0,
    );
    await tap(find.text('Save'));
    await tap(find.text('Done'));
    expectExactSelection(Board);
    expect(session.game, same(game));
    final restored = Session.load(session.save());
    expect(restored.prefs.palette, (0xffffff, 0xf632e0));
    expect(restored.prefs.cleanup, isFalse);
    expect(restored.game!.position.encode(), before);
    expect(restored.game!.undoStack, isNotEmpty);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
