import 'package:shared_preferences/shared_preferences.dart';

import 'game/session.dart';

class Storage {
  final _prefs = SharedPreferencesAsync();
  Future<void> _tail = Future.value();
  static const _key = 'sudoaptku.session';
  bool recovered = false;
  Future<Session> read() async {
    for (final key in [_key, '$_key.backup']) {
      try {
        final raw = await _prefs.getString(key);
        if (raw != null) return Session.load(raw);
      } catch (_) {
        recovered = true;
      }
    }
    return Session();
  }

  Future<void> write(Session session) {
    final raw = session.save();
    final pending = _tail.then((_) async {
      await _prefs.setString(_key, raw);
      await _prefs.setString('$_key.backup', raw);
    });
    _tail = pending.catchError((Object _) {});
    return pending;
  }
}
