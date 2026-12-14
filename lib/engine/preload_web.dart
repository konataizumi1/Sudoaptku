import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';
import 'model.dart';

@JS('Worker')
extension type _Worker._(JSObject _) implements JSObject {
  external _Worker(String url);
  external set onmessage(JSFunction callback);
  external set onerror(JSFunction callback);
  external void postMessage(JSString data);
  external void terminate();
}
extension type _Message._(JSObject _) implements JSObject {
  external JSString get data;
}

Future<Puzzle?> preload(Mode m, Level l, int seed) async {
  final worker = _Worker('puzzles.js');
  final answer = Completer<Puzzle?>();
  try {
    worker.onmessage = ((_Message e) {
      final data = jsonDecode(e.data.toDart);
      answer.complete(data == null ? null : Puzzle.decode(data));
    }).toJS;
    worker.onerror = ((JSObject e) {
      answer.completeError(StateError('Web worker unavailable'));
    }).toJS;
    worker.postMessage(jsonEncode([m.index, l.index, seed]).toJS);
    return await answer.future.timeout(const Duration(seconds: 15));
  } finally {
    worker.terminate();
  }
}
