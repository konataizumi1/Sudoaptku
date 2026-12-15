import '../engine/model.dart';
import '../engine/logic.dart';
import '../engine/solver.dart';

class Preferences {
  bool dark = false,
      highlight = true,
      matching = true,
      conflicts = true,
      check = true,
      cleanup = true,
      viewer = true;
  (int, int)? colors;
  (int, int) get palette =>
      colors ?? (dark ? (0x191919, 0xf6f6f6) : (0xffffff, 0x171717));
  int limit = 3;
  Json encode() => {
    'dark': dark,
    if (colors != null) 'colors': [palette.$1, palette.$2],
    'highlight': highlight,
    'matching': matching,
    'conflicts': conflicts,
    'check': check,
    'checkingVersion': 1,
    'cleanup': cleanup,
    'viewer': viewer,
    'limit': limit,
  };
  Preferences();
  Preferences.decode(Json j) {
    dark = j['dark'];
    if (j['colors'] case [
      int bg,
      int accent,
    ] when bg >= 0 && bg <= 0xffffff && accent >= 0 && accent <= 0xffffff) {
      colors = (bg, accent);
    }
    highlight = j['highlight'];
    matching = j['matching'];
    conflicts = j['conflicts'];
    check = j['check'];
    cleanup = j['cleanup'];
    viewer = j['viewer'];
    limit = j['limit'];
    // Upgrade the pre-release defaults once. Later opt-outs stay disabled.
    if (!j.containsKey('checkingVersion') && !check && limit == 0) {
      check = true;
      limit = 3;
    }
    require([0, 3, 5, 10].contains(limit));
  }
}

class Position {
  final List<int> values, notes;
  Position(this.values, this.notes);
  Position copy() => Position(values.toList(), notes.toList());
  Json encode() => {'v': values.join(), 'n': notes};
  factory Position.decode(Json j, Puzzle p) {
    final v = grid(j['v']);
    final n = List<int>.from(j['n']);
    require(
      n.length == 81 &&
          cells.every(
            (i) =>
                (p.clues[i] == 0 || p.clues[i] == v[i]) &&
                n[i] >= 0 &&
                n[i] <= full &&
                (v[i] == 0 || n[i] == 0),
          ),
    );
    return Position(v, n);
  }
}

class Game {
  final Puzzle puzzle;
  late Position position = Position(puzzle.clues.toList(), List.filled(81, 0));
  final undoStack = <Position>[], redoStack = <Position>[];
  int selected = 0, seconds = 0, mistakes = 0;
  bool pencil = false, paused = false, recorded = false;
  Game(this.puzzle) {
    selected = puzzle.clues.indexOf(0);
    if (selected < 0) selected = 0;
  }
  List<int> get values => position.values;
  List<int> get notes => position.notes;
  bool get complete => cells.every((i) => values[i] == puzzle.solution[i]);
  bool incorrect(int i, Preferences prefs) =>
      prefs.check && values[i] != 0 && values[i] != puzzle.solution[i];
  bool failed(Preferences prefs) =>
      prefs.check && prefs.limit > 0 && mistakes >= prefs.limit && !complete;
  void _save() {
    undoStack.add(position);
    if (undoStack.length > 150) undoStack.removeAt(0);
    redoStack.clear();
    position = position.copy();
  }

  void undo() {
    if (paused || undoStack.isEmpty || complete) return;
    redoStack.add(position);
    position = undoStack.removeLast();
  }

  void redo() {
    if (paused || redoStack.isEmpty || complete) return;
    undoStack.add(position);
    position = redoStack.removeLast();
  }

  void enter(int d, Preferences prefs) {
    final i = selected;
    if (d < 0 ||
        d > 9 ||
        paused ||
        complete ||
        failed(prefs) ||
        puzzle.clues[i] != 0)
      return;
    if (pencil && d != 0) {
      if (values[i] != 0) return;
      _save();
      notes[i] ^= bit(d);
      return;
    }
    if (d == values[i] && notes[i] == 0) return;
    _save();
    values[i] = d;
    notes[i] = 0;
    if (d == 0) return;
    if (incorrect(i, prefs)) mistakes++;
    if (prefs.cleanup) {
      for (final p in peers[i]) {
        notes[p] &= ~bit(d);
      }
      final cage = puzzle.at[i];
      if (cage != null) {
        for (final p in cage.members) {
          notes[p] &= ~bit(d);
        }
      }
    }
  }

  void fill() {
    if (paused || complete) return;
    final options = candidates(values, puzzle.cages);
    _save();
    for (final i in cells) {
      notes[i] = values[i] == 0 ? options[i] : 0;
    }
  }

  Set<int> get conflicts {
    final result = <int>{};
    for (final i in cells) {
      if (values[i] != 0 && peers[i].any((p) => values[p] == values[i]))
        result.add(i);
    }
    for (final c in puzzle.cages) {
      final entered = c.members.where((i) => values[i] != 0);
      final mask = entered.fold<int>(0, (m, i) => m | bit(values[i]));
      if (size(mask) != entered.length ||
          !c.combinations.any((set) => set & mask == mask))
        result.addAll(entered);
    }
    return result;
  }

  String hint() {
    if (paused || complete) return '';
    final wrong = cells.where(
      (i) => values[i] != 0 && values[i] != puzzle.solution[i],
    );
    if (wrong.isNotEmpty) {
      selected = wrong.first;
      return 'Check the entry in ${location(selected)}.';
    }
    final logic = Logic(values, puzzle.cages)..solve(one: true);
    final h = logic.hint;
    if (h == null) return 'No supported deduction found.';
    selected = h.cell;
    return '${h.reason}\nLook at ${location(selected)}.';
  }

  String location(int i) => 'row ${i ~/ 9 + 1}, column ${i % 9 + 1}';
  List<int> combinations() {
    final c = puzzle.at[selected];
    if (c == null) return [];
    return Supports(candidates(values), c.members, c.combinations).sets;
  }

  Json encode() => {
    'p': puzzle.encode(),
    'now': position.encode(),
    'undo': undoStack.map((p) => p.encode()).toList(),
    'redo': redoStack.map((p) => p.encode()).toList(),
    'selected': selected,
    'time': seconds,
    'mistakes': mistakes,
    'pencil': pencil,
    'recorded': recorded,
    'paused': paused,
  };
  factory Game.decode(Json j) {
    final p = Puzzle.decode(j['p']);
    require(Solver(p.cages, 5000).count(p.clues) == 1);
    final game = Game(p)
      ..position = Position.decode(j['now'], p)
      ..selected = j['selected']
      ..seconds = j['time']
      ..mistakes = j['mistakes']
      ..pencil = j['pencil']
      ..paused = j['paused']
      ..recorded = j['recorded'];
    require(
      cells.contains(game.selected) && game.seconds >= 0 && game.mistakes >= 0,
    );
    for (final key in ['undo', 'redo']) {
      final stack = j[key] as List;
      require(stack.length <= 150);
      (key == 'undo' ? game.undoStack : game.redoStack).addAll(
        stack.map((item) => Position.decode(item, p)),
      );
    }
    return game;
  }
}

String elapsed(int seconds) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${seconds >= 3600 ? '${seconds ~/ 3600}:' : ''}${two(seconds ~/ 60 % 60)}:${two(seconds % 60)}';
}
