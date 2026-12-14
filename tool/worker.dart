import 'dart:convert';
import 'dart:js_interop';
import 'package:sudoaptku/engine/generator.dart';
import 'package:sudoaptku/engine/model.dart';

@JS('self.onmessage')
external set onMessage(JSFunction callback);
@JS('self.postMessage')
external void send(JSString data);
extension type Message._(JSObject _) implements JSObject {
  external JSString get data;
}
void main() {
  onMessage = ((Message event) {
    final data = jsonDecode(event.data.toDart);
    final puzzle = generate(
      Mode.values[data[0]],
      Level.values[data[1]],
      data[2],
      attempts: batchSize,
    );
    send(jsonEncode(puzzle?.encode()).toJS);
  }).toJS;
}
