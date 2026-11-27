import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindboost/domain/catalog.dart';
import 'package:mindboost/domain/profile.dart';
import 'package:mindboost/domain/round_rules.dart';

class RoundHarness with RoundRules {
  RoundHarness(this.game, this.level) {
    newTurn();
  }
  @override
  final Game game;
  @override
  final Level level;
  @override
  int elapsedMs = 0;
  Result? result;
  @override
  void updateRound(void Function() change) => change();
  @override
  void onFinish(Result result) => this.result = result;
  @override
  void onSignalShown() {}
  void advance() {
    elapsedMs = due + 1;
    tick();
  }
}

void main() {
  test(
    'A saved Sudoku restores the exact board, selected square and accuracy',
    () {
      final original = RoundHarness(Game.sudoku, Level.hard);
      final first = original.chosen;
      original.enterSudoku(original.sudoku!.solution[first]);
      final restored = RoundHarness(Game.sudoku, Level.hard)
        ..restore(jsonDecode(jsonEncode(original.snapshot())));
      expect(restored.cells, original.cells);
      expect(restored.chosen, original.chosen);
      expect(restored.sudoku!.solution, original.sudoku!.solution);
      expect(restored.correct, 1);
      expect(restored.attempts, 1);
    },
  );
  for (final g in Game.values) {
    for (final level in Level.values) {
      test('${g.title} can be completed on ${level.label}', () {
        final r = RoundHarness(g, level);
        while (r.result == null) {
          switch (g) {
            case Game.arithmetic || Game.pattern:
              r.chooseAnswer(r.choice!.answer);
            case Game.sequence:
              r.advance();
              for (final d in r.digits.split('')) {
                r.enterDigit(d);
              }
              r.enterDigit('✓');
            case Game.numbers || Game.symbols:
              r.findOdd(r.hunt!.odd);
            case Game.reaction:
              r.advance();
              r.elapsedMs += 243;
              r.react();
            case Game.pairs:
              final first = r.cards.asMap().keys.firstWhere(
                (i) => !r.matched.contains(i),
              );
              final other = r.cards.asMap().keys.firstWhere(
                (i) => i != first && r.cards[i] == r.cards[first],
              );
              r.flip(first);
              r.flip(other);
            case Game.sudoku:
              while (r.chosen >= 0) {
                r.enterSudoku(r.sudoku!.solution[r.chosen]);
              }
            case Game.writing:
              while (!r.locked) {
                r.ink = List.of(r.letter.strokes[r.strokeIndex]);
                r.traceEnd();
              }
          }
          r.advance();
        }
        final result = r.result!;
        expect(result.attempts, greaterThan(0));
        expect(result.correct, result.attempts);
        expect(result.points, greaterThan(0));
      });
    }
  }
}
