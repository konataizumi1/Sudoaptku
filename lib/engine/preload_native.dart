import 'package:flutter/foundation.dart';
import 'generator.dart';
import 'model.dart';

Puzzle? _batch((Mode, Level, int) job) =>
    generate(job.$1, job.$2, job.$3, attempts: batchSize);
Future<Puzzle?> preload(Mode m, Level l, int seed) =>
    compute(_batch, (m, l, seed));
