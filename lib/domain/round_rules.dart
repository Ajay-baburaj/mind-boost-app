import 'dart:math';
import 'catalog.dart';
import 'challenges.dart';
import 'profile.dart';

/// The presentation supplies an active clock and a notification boundary.
/// Round state never reads wall-clock time or platform services.
mixin RoundRules {
  Game get game;
  Level get level;
  int get elapsedMs;
  void updateRound(void Function() change);
  void onSignalShown();
  void onFinish(Result result);
  final factory = ChallengeFactory();
  int turn = 0,
      correct = 0,
      attempts = 0,
      due = 0,
      first = -1,
      second = -1,
      chosen = -1;
  String note = '', digits = '', typed = '';
  bool waiting = false,
      visible = false,
      locked = false,
      signal = false,
      finished = false;
  Choice? choice;
  List<int> cards = [], cells = [];
  final matched = <int>{};
  ({List<String> cells, int odd})? hunt;
  SudokuBoard? sudoku;
  final reactionTimes = <int>[];
  int signaledAt = 0;
  late Letter letter;
  int strokeIndex = 0;
  Stroke ink = [];
  int get rounds => switch (game) {
    Game.pairs || Game.sudoku => 1,
    Game.writing || Game.reaction || Game.sequence => 3,
    _ => 5,
  };
  void newTurn() {
    note = '';
    locked = false;
    waiting = false;
    visible = false;
    signal = false;
    first = -1;
    second = -1;
    chosen = -1;
    ink = [];
    strokeIndex = 0;
    switch (game) {
      case Game.arithmetic:
        choice = factory.math(level, turn);
      case Game.pattern:
        choice = factory.pattern(level);
      case Game.sequence:
        digits = factory.digits(level);
        typed = '';
        visible = true;
        due = elapsedMs + [2600, 3000, 3400][level.index];
      case Game.pairs:
        cards = factory.deck(level);
        matched.clear();
      case Game.symbols || Game.numbers:
        hunt = factory.hunt(game, level);
      case Game.sudoku:
        sudoku = factory.sudoku(level);
        cells = List.of(sudoku!.clues);
        chosen = cells.indexOf(0);
      case Game.reaction:
        waiting = true;
        due =
            elapsedMs +
            1100 +
            factory.rng.nextInt([1800, 2700, 3600][level.index]);
      case Game.writing:
        letter = letterFor(level, turn);
    }
  }

  Json snapshot() => {
    'level': level.name,
    'turn': turn,
    'correct': correct,
    'attempts': attempts,
    'remaining': max(0, due - elapsedMs),
    'first': first,
    'second': second,
    'chosen': chosen,
    'note': note,
    'digits': digits,
    'typed': typed,
    'visible': visible,
    'locked': locked,
    'matched': matched.toList(),
    'cards': List.of(cards),
    'cells': List.of(cells),
    'reactionTimes': List.of(reactionTimes),
    'strokeIndex': strokeIndex,
    if (choice != null)
      'choice': [choice!.prompt, choice!.answer, choice!.options],
    if (hunt != null) 'hunt': [hunt!.cells, hunt!.odd],
    if (sudoku != null)
      'sudoku': [sudoku!.size, sudoku!.clues, sudoku!.solution],
  };

  void restore(Json saved) {
    turn = saved['turn'];
    newTurn();
    correct = saved['correct'];
    attempts = saved['attempts'];
    first = saved['first'];
    second = saved['second'];
    chosen = saved['chosen'];
    note = saved['note'];
    digits = saved['digits'];
    typed = saved['typed'];
    visible = saved['visible'];
    locked = saved['locked'];
    strokeIndex = saved['strokeIndex'];
    matched
      ..clear()
      ..addAll(List<int>.from(saved['matched']));
    cards = List<int>.from(saved['cards']);
    cells = List<int>.from(saved['cells']);
    reactionTimes
      ..clear()
      ..addAll(List<int>.from(saved['reactionTimes']));
    final q = saved['choice'], h = saved['hunt'], p = saved['sudoku'];
    if (q != null) choice = Choice(q[0], q[1], List<int>.from(q[2]));
    if (h != null) hunt = (cells: List<String>.from(h[0]), odd: h[1] as int);
    if (p != null) {
      sudoku = SudokuBoard(p[0], List<int>.from(p[1]), List<int>.from(p[2]));
    }
    // A live reaction cue must be presented afresh after a cold launch.
    if (game != Game.reaction || locked) {
      due = elapsedMs + (saved['remaining'] as int);
    }
    if (locked) waiting = false;
  }

  void tick() {
    if (finished) return;
    final t = elapsedMs;
    if (locked && t >= due) {
      if (game == Game.pairs && matched.length < cards.length) {
        updateRound(() {
          first = -1;
          second = -1;
          locked = false;
          note = '';
        });
      } else if (turn + 1 >= rounds) {
        finish();
      } else {
        updateRound(() {
          turn++;
          newTurn();
        });
      }
    } else if (!locked && visible && t >= due) {
      updateRound(() => visible = false);
    } else if (!locked && waiting && t >= due) {
      updateRound(() {
        waiting = false;
        signal = true;
        signaledAt = elapsedMs;
        onSignalShown();
      });
    }
  }

  void finish() {
    if (finished) return;
    finished = true;
    final ms = reactionTimes.isEmpty ? null : reactionTimes.reduce(min);
    final accuracy = attempts == 0 ? 0.0 : correct / attempts;
    final speed = game == Game.reaction && ms != null
        ? (1000 / (ms + 100)).clamp(.5, 2.0)
        : 1.0;
    onFinish(
      Result(
        game,
        level,
        correct,
        attempts,
        (100 * accuracy * (1 + level.index * .5) * speed).round(),
        reactionMs: ms,
      ),
    );
  }

  void answered(bool success, String feedback) {
    if (locked || finished) return;
    updateRound(() {
      attempts++;
      if (success) correct++;
      note = feedback;
      locked = true;
      due = elapsedMs + 850;
    });
  }

  void flip(int i) {
    if (locked || i == first || matched.contains(i)) return;
    if (first < 0) {
      updateRound(() => first = i);
      return;
    }
    updateRound(() {
      second = i;
      attempts++;
      if (cards[first] == cards[i]) {
        matched.addAll([first, i]);
        correct++;
        note = 'Pair found';
      } else {
        note = 'Try another pair';
      }
      locked = true;
      due = elapsedMs + 750;
    });
  }

  void enterSudoku(int digit) {
    if (chosen < 0 || locked) return;
    updateRound(() {
      attempts++;
      if (sudoku!.solution[chosen] != digit) {
        note = 'That digit doesn’t fit this square.';
        return;
      }
      correct++;
      cells[chosen] = digit;
      chosen = cells.indexOf(0);
      note = '';
      if (chosen < 0) {
        note = 'Puzzle complete';
        locked = true;
        due = elapsedMs + 700;
      }
    });
  }

  void traceEnd() {
    if (ink.isEmpty || locked) return;
    final ok = followsStroke(letter.strokes[strokeIndex], ink, level);
    updateRound(() {
      attempts++;
      if (ok) {
        correct++;
        strokeIndex++;
        note = 'Stroke complete';
      } else {
        note = 'Try again. Follow the guide from the dot.';
      }
      ink = [];
      if (strokeIndex == letter.strokes.length) {
        locked = true;
        note = 'Letter complete';
        due = elapsedMs + 700;
      }
    });
  }

  void chooseAnswer(int answer) {
    final ok = answer == choice!.answer;
    answered(ok, ok ? 'Correct' : 'Answer: ${choice!.answer}');
  }

  void findOdd(int i) {
    final ok = i == hunt!.odd;
    answered(ok, ok ? 'Found it' : 'Look for ${hunt!.cells[hunt!.odd]}');
  }

  void enterDigit(String key) {
    if (locked || visible) return;
    if (key == '✓') {
      if (typed.length == digits.length) {
        answered(
          typed == digits,
          typed == digits ? 'Correct recall' : 'Sequence: $digits',
        );
      }
    } else if (key == '⌫') {
      if (typed.isNotEmpty) {
        updateRound(() => typed = typed.substring(0, typed.length - 1));
      }
    } else if (typed.length < digits.length) {
      updateRound(() => typed += key);
    }
  }

  void react() {
    if (locked) return;
    if (!signal) {
      waiting = false;
      answered(false, 'Too early');
    } else {
      final ms = max(1, elapsedMs - signaledAt);
      reactionTimes.add(ms);
      answered(true, '$ms ms');
    }
  }
}
