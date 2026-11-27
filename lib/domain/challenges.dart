import 'dart:math';
import 'catalog.dart';

class Choice {
  const Choice(this.prompt, this.answer, this.options);
  final String prompt;
  final int answer;
  final List<int> options;
}

class ChallengeFactory {
  ChallengeFactory([Random? random]) : rng = random ?? Random();
  final Random rng;
  Choice _choice(String prompt, int answer, int spread) {
    final options = {answer};
    while (options.length < 4) {
      options.add(max(0, answer + rng.nextInt(2 * spread + 1) - spread));
    }
    return Choice(prompt, answer, options.toList()..shuffle(rng));
  }

  Choice math(Level level, int turn) {
    final k = level.index, maxValue = [10, 30, 80][k];
    var a = 1 + rng.nextInt(maxValue), b = 1 + rng.nextInt(maxValue);
    switch (turn % 4) {
      case 0:
        return _choice('$a + $b', a + b, 6 + k * 4);
      case 1:
        if (a < b) {
          final c = a;
          a = b;
          b = c;
        }
        return _choice('$a − $b', a - b, 6 + k * 4);
      case 2:
        a = 2 + rng.nextInt(4 + k * 6);
        b = 2 + rng.nextInt(4 + k * 6);
        return _choice('$a × $b', a * b, 7 + k * 4);
      default:
        a = 2 + rng.nextInt(5 + k * 7);
        b = 2 + rng.nextInt(4 + k * 5);
        return _choice('${a * b} ÷ $b', a, 5 + k * 2);
    }
  }

  Choice pattern(Level level) {
    var v = 1 + rng.nextInt(10);
    final step = 2 + rng.nextInt(4), alt = step + 1 + rng.nextInt(3);
    final values = [v];
    for (var i = 0; i < 5; i++) {
      v = switch (level) {
        Level.easy => v + step,
        Level.medium => v + (i.isEven ? step : alt),
        Level.hard => v + step + i * 2,
      };
      values.add(v);
    }
    return _choice('${values.take(5).join('   ')}   ?', values.last, 8);
  }

  String digits(Level level) =>
      List.generate(3 + level.index * 2, (_) => rng.nextInt(10)).join();
  List<int> deck(Level level) {
    final pairs = [3, 6, 8][level.index];
    return [
      ...List.generate(pairs, (i) => i),
      ...List.generate(pairs, (i) => i),
    ]..shuffle(rng);
  }

  ({List<String> cells, int odd}) hunt(Game game, Level level) {
    final size = [9, 16, 25][level.index], odd = rng.nextInt(size);
    final pair = game == Game.symbols
        ? ([
            ['◇', '◆'],
            ['⊖', '⊕'],
            ['◁', '▷'],
            ['□', '▣'],
          ]..shuffle(rng)).first
        : ([
            ['68', '86'],
            ['52', '25'],
            ['38', '83'],
            ['96', '69'],
          ]..shuffle(rng)).first;
    return (
      cells: List.generate(size, (i) => pair[i == odd ? 1 : 0]),
      odd: odd,
    );
  }

  SudokuBoard sudoku(Level level) {
    final small = level == Level.easy;
    final n = small ? 4 : 9;
    // Both source puzzles have a unique solution. Digit permutations and
    // reflections preserve uniqueness and the box boundaries.
    final raw = small
        ? '1004041001034020'
        : '530070000600195000098000060800060003400803001700020006060000280000419005000080079';
    final solved = small
        ? '1234341221434321'
        : '534678912672195348198342567859761423426853791713924856961537284287419635345286179';
    final perm = List.generate(n, (i) => i + 1)..shuffle(rng);
    final flip = rng.nextBool(),
        transpose = rng.nextBool(),
        reverse = rng.nextBool();
    final clues = List.filled(n * n, 0), solution = List.filled(n * n, 0);
    for (var i = 0; i < n * n; i++) {
      int r = i ~/ n, c = i % n;
      if (flip) r = n - 1 - r;
      if (reverse) c = n - 1 - c;
      final j = transpose ? c * n + r : r * n + c;
      final given = int.parse(raw[i]);
      clues[j] = given == 0 ? 0 : perm[given - 1];
      solution[j] = perm[int.parse(solved[i]) - 1];
    }
    if (level == Level.medium) {
      final blanks = List.generate(
        n * n,
        (i) => i,
      ).where((i) => clues[i] == 0).toList()..shuffle(rng);
      for (final i in blanks.take(16)) {
        clues[i] = solution[i];
      }
    }
    return SudokuBoard(n, clues, solution);
  }
}

class SudokuBoard {
  const SudokuBoard(this.size, this.clues, this.solution);
  final int size;
  final List<int> clues, solution;
}

typedef Dot = Point<double>;
typedef Stroke = List<Dot>;

class Letter {
  const Letter(this.name, this.strokes);
  final String name;
  final List<Stroke> strokes;
}

const _a = Letter('A', [
  [Dot(.20, .80), Dot(.50, .18), Dot(.80, .80)],
  [Dot(.34, .55), Dot(.66, .55)],
]);
const _l = Letter('L', [
  [Dot(.32, .20), Dot(.32, .78), Dot(.74, .78)],
]);
const _v = Letter('V', [
  [Dot(.17, .22), Dot(.50, .80), Dot(.83, .22)],
]);
const _m = Letter('M', [
  [Dot(.15, .80), Dot(.15, .20), Dot(.50, .58), Dot(.85, .20), Dot(.85, .80)],
]);
const _w = Letter('W', [
  [Dot(.08, .23), Dot(.28, .79), Dot(.50, .38), Dot(.72, .79), Dot(.92, .23)],
]);
const _r = Letter('R', [
  [
    Dot(.27, .80),
    Dot(.27, .20),
    Dot(.58, .20),
    Dot(.70, .29),
    Dot(.70, .41),
    Dot(.58, .50),
    Dot(.27, .50),
  ],
  [Dot(.49, .50), Dot(.75, .80)],
]);
Letter letterFor(Level level, int turn) => switch (level) {
  Level.easy => [_l, _v, _a][turn % 3],
  Level.medium => [_a, _m, _w][turn % 3],
  Level.hard => [_r, _w, _m][turn % 3],
};
List<Dot> _sample(Stroke path) {
  final out = <Dot>[path.first];
  for (var i = 1; i < path.length; i++) {
    final start = path[i - 1],
        end = path[i],
        steps = max(1, (start.distanceTo(end) / .012).ceil());
    for (var j = 1; j <= steps; j++) {
      out.add(
        Dot(
          start.x + (end.x - start.x) * j / steps,
          start.y + (end.y - start.y) * j / steps,
        ),
      );
    }
  }
  return out;
}

bool followsStroke(Stroke target, Stroke drawn, Level level) {
  if (drawn.length < 2) return false;
  final tolerance = [.105, .082, .064][level.index];
  final guide = _sample(target), ink = _sample(drawn);
  if (ink.first.distanceTo(guide.first) > tolerance ||
      ink.last.distanceTo(guide.last) > tolerance) {
    return false;
  }
  int cursor = 0, near = 0;
  for (final p in ink) {
    if (guide.any((g) => g.distanceTo(p) <= tolerance)) near++;
    while (cursor < guide.length && p.distanceTo(guide[cursor]) <= tolerance) {
      cursor++;
    }
  }
  double length(Stroke s) => [
    for (var i = 1; i < s.length; i++) s[i].distanceTo(s[i - 1]),
  ].fold(0.0, (a, b) => a + b);
  return cursor == guide.length &&
      near / ink.length >= .88 &&
      length(drawn) <= length(target) * 1.65;
}
