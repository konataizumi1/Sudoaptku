import 'dart:isolate';
import 'dart:math';
import 'package:sudoaptku/engine/generator.dart';
import 'package:sudoaptku/engine/model.dart';
import 'package:sudoaptku/game/session.dart';

Future<Puzzle?> isolated(Mode m, Level l, int seed) =>
    Isolate.run(() => generate(m, l, seed, attempts: batchSize));

Future<void> main(List<String> args) async {
  final count = int.parse(args.first);
  if (count < 1) throw ArgumentError('Provide a positive sample size');
  final state = Session()..cursor = 878000000;
  final all = Stopwatch()..start();
  for (final mode in Mode.values) {
    for (final level in Level.values) {
      final samples = <int>[];
      final begin = state.cursor;
      for (int n = 0; n < count; n++) {
        final watch = Stopwatch()..start();
        final p = await state.produce((mode, level), isolated, () => false);
        if (p == null)
          throw StateError('No verified $mode $level at ${state.cursor}');
        samples.add(watch.elapsedMicroseconds);
        state.start(p);
      }
      samples.sort();
      String ms(num us) => (us / 1000).toStringAsFixed(2);
      final median = (samples[(count - 1) ~/ 2] + samples[count ~/ 2]) / 2;
      final mean = samples.reduce((a, b) => a + b) / count;
      final p95 = samples[max(0, (count * .95).ceil() - 1)];
      print(
        '${mode.name} ${level.name} n=$count batches=${(state.cursor - begin) ~/ batchSize} mean=${ms(mean)} median=${ms(median)} p95=${ms(p95)} max=${ms(samples.last)} ms',
      );
    }
  }
  print('Total ${all.elapsedMilliseconds} ms');
}
