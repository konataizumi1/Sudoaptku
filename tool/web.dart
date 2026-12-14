import 'dart:convert';
import 'dart:io';

void main() async {
  final dir = Directory('build/web');
  final result = await Process.run(Platform.resolvedExecutable, [
    'compile',
    'js',
    '-O2',
    '--no-source-maps',
    'tool/worker.dart',
    '-o',
    'build/web/puzzles.js',
  ]);
  if (result.exitCode != 0)
    throw StateError('${result.stdout}\n${result.stderr}');
  final files = dir
      .listSync(recursive: true)
      .whereType<File>()
      .map((f) => f.path.substring(dir.path.length + 1).replaceAll('\\', '/'))
      .where(
        (path) =>
            !path.startsWith('.') &&
            !path.endsWith('.map') &&
            !path.endsWith('.symbols') &&
            !path.endsWith('.deps') &&
            !path.contains('skwasm') &&
            !path.contains('wimp') &&
            !path.contains('service_worker') &&
            path != 'offline.js',
      )
      .toList();
  final script = File('tool/offline.js').readAsStringSync();
  File('build/web/offline.js').writeAsStringSync(
    "const version='sudoaptku-${DateTime.now().millisecondsSinceEpoch}';\nconst assets=${jsonEncode(files)};\n$script",
  );
  final index = File('build/web/index.html');
  index.writeAsStringSync(
    index.readAsStringSync().replaceFirst(
      '</body>',
      """<script>if('serviceWorker' in navigator)navigator.serviceWorker.register('./offline.js');</script></body>""",
    ),
  );
  print('Packaged worker and ${files.length} offline resources.');
}
