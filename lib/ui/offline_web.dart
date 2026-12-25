import 'dart:js_interop';
import 'package:material_ui/material_ui.dart';
import '../game/session.dart';
import 'theme.dart';

@JS('offlineStatus')
external String get _status;
@JS('exportGame')
external void _download(String data);
@JS('importGame')
external JSPromise<JSString?> _upload();

Widget _statusLabel() => StreamBuilder<String>(
  initialData: _status,
  stream: Stream.periodic(
    const Duration(seconds: 1),
    (_) => _status,
  ).distinct(),
  builder: (_, snapshot) => Text(snapshot.requireData),
);

Widget? offlineTile(Session session) => Builder(
  builder: (context) => ListTile(
    contentPadding: EdgeInsets.zero,
    title: const Text('Offline play & backups'),
    subtitle: _statusLabel(),
    trailing: const Icon(Icons.chevron_right),
    onTap: () async {
      final restored = await showDialog<Session>(
        context: context,
        builder: (_) => _Backups(session),
      );
      if (restored != null && context.mounted) Navigator.pop(context, restored);
    },
  ),
);

class _Backups extends StatefulWidget {
  final Session session;
  const _Backups(this.session);
  @override
  State<_Backups> createState() => _BackupsState();
}

class _BackupsState extends State<_Backups> {
  Session? pending;
  bool busy = false;
  String? error;
  Future<void> read() async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final data = (await _upload().toDart)?.toDart;
      if (data == null || !mounted) return;
      final decoded = Session.load(data);
      if (decoded.game == null) throw const FormatException();
      pending = decoded;
    } catch (_) {
      error = 'Cannot read this backup. Your current progress is unchanged.';
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final game = pending?.game;
    return AlertDialog(
      scrollable: true,
      title: Text(game == null ? 'Offline play & backups' : 'Restore backup?'),
      content: SizedBox(
        width: 340,
        child: game != null
            ? Text(
                'Replace the current game, settings and statistics with the backup of ${description(game.puzzle)}?',
              )
            : Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _statusLabel(),
                  const SizedBox(height: 8),
                  const Text(
                    'On iPhone, use Safari → Share → Add to Home Screen. Open the icon while online and wait for “Ready offline” before disconnecting.',
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Progress stays on this device. Save a copy in Files before clearing website data or changing phones.',
                  ),
                  if (error != null)
                    Text(
                      error!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  const SizedBox(height: 8),
                  OutlinedButton(
                    onPressed: busy
                        ? null
                        : () => _download(widget.session.save()),
                    child: const Text('Download backup'),
                  ),
                  TextButton(
                    onPressed: busy ? null : read,
                    child: const Text('Choose backup file'),
                  ),
                ],
              ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(game == null ? 'Done' : 'Cancel'),
        ),
        if (game != null)
          FilledButton(
            onPressed: () => Navigator.pop(context, pending),
            child: const Text('Restore'),
          ),
      ],
    );
  }
}
