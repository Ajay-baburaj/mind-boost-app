import 'dart:convert';
import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindboost/application/controller.dart';
import 'package:mindboost/data/profile_store.dart';
import 'package:mindboost/domain/catalog.dart';
import 'package:mindboost/domain/challenges.dart';
import 'package:mindboost/domain/profile.dart';

class MemoryStore implements ProfileStore {
  String? value;
  bool reject = false;
  @override
  Future<Profile> load() async =>
      value == null ? Profile() : Profile.fromJson(jsonDecode(value!));
  @override
  Future<void> save(Profile p) async {
    if (reject) throw StateError('Storage full');
    value = jsonEncode(p.toJson());
  }
}

void main() {
  for (final level in Level.values) {
    test(
      'Valid arithmetic, recall, matching, focus and patterns at ${level.name}',
      () {
        final f = ChallengeFactory(Random(98));
        for (var i = 0; i < 100; i++) {
          final q = f.math(level, i),
              parts = q.prompt.split(' '),
              a = int.parse(parts[0]),
              b = int.parse(parts[2]);
          final expected = switch (parts[1]) {
            '+' => a + b,
            '−' => a - b,
            '×' => a * b,
            _ => a ~/ b,
          };
          expect(q.answer, expected);
          expect(q.options.toSet().length, 4);
          expect(q.options, contains(expected));
          expect(f.digits(level).length, 3 + 2 * level.index);
          final deck = f.deck(level);
          for (final card in deck.toSet()) {
            expect(deck.where((n) => n == card).length, 2);
          }
          for (final g in [Game.symbols, Game.numbers]) {
            final hunt = f.hunt(g, level);
            expect(
              hunt.cells.where((v) => v == hunt.cells[hunt.odd]).length,
              1,
            );
          }
          final pattern = f.pattern(level);
          final ns = RegExp(
            r'\d+',
          ).allMatches(pattern.prompt).map((m) => int.parse(m[0]!)).toList();
          final diff = switch (level) {
            Level.easy => ns[1] - ns[0],
            Level.medium => ns[1] - ns[0],
            Level.hard => ns[4] - ns[3] + 2,
          };
          expect(pattern.answer, ns.last + diff);
        }
      },
    );
    test(
      'Sudoku is uniquely solvable and respects all clues at ${level.name}',
      () {
        for (var seed = 0; seed < 12; seed++) {
          final board = ChallengeFactory(Random(seed)).sudoku(level),
              n = board.size,
              box = sqrt(n).toInt(),
              cells = List.of(board.clues);
          int count = 0;
          void solve() {
            if (count >= 2) return;
            int pos = -1;
            var options = <int>[];
            for (var i = 0; i < cells.length; i++) {
              if (cells[i] != 0) continue;
              final row = i ~/ n, col = i % n;
              final candidates = [
                for (var d = 1; d <= n; d++)
                  if (!List.generate(
                    n,
                    (k) => [
                      cells[row * n + k],
                      cells[k * n + col],
                      cells[(row ~/ box * box + k ~/ box) * n +
                          col ~/ box * box +
                          k % box],
                    ],
                  ).expand((e) => e).contains(d))
                    d,
              ];
              if (candidates.isEmpty) return;
              if (pos < 0 || candidates.length < options.length) {
                pos = i;
                options = candidates;
              }
            }
            if (pos < 0) {
              count++;
              expect(cells, board.solution);
              return;
            }
            for (final d in options) {
              cells[pos] = d;
              solve();
              cells[pos] = 0;
            }
          }

          solve();
          expect(count, 1);
        }
      },
    );
    test(
      'Tracing checks stroke order, shape and endpoints at ${level.name}',
      () {
        for (var turn = 0; turn < 3; turn++) {
          for (final stroke in letterFor(level, turn).strokes) {
            expect(followsStroke(stroke, stroke, level), isTrue);
            expect(
              followsStroke(stroke, stroke.reversed.toList(), level),
              isFalse,
            );
            expect(followsStroke(stroke, [stroke.first], level), isFalse);
            expect(
              followsStroke(stroke, [
                stroke.first,
                const Dot(.99, .01),
                stroke.last,
              ], level),
              isFalse,
            );
          }
        }
      },
    );
  }
  test(
    'Concurrent changes persist, failed writes leave state intact, and new controller reloads history',
    () async {
      final disk = MemoryStore();
      ProviderContainer open() =>
          ProviderContainer(overrides: [storeProvider.overrideWithValue(disk)]);
      var c = open();
      await c.read(profileProvider.future);
      final repo = c.read(profileProvider.notifier),
          day = dayKey(DateTime(2026, 11, 26));
      await Future.wait([
        repo.habit(day, 0),
        repo.habit(day, 6),
        repo.theme('dark'),
        repo.level(Level.hard),
        repo.record(
          day,
          75,
          slot: 0,
          result: const Result(Game.arithmetic, Level.easy, 4, 5, 80),
        ),
      ]);
      await repo.plan(day, [
        const Slot(Game.writing, 6),
        const Slot(Game.sudoku, 12),
        const Slot(Game.reaction, 12),
      ]);
      disk.reject = true;
      await expectLater(repo.habit(day, 1), throwsStateError);
      expect(c.read(profileProvider).requireValue.view(day).habits, {0, 6});
      disk.reject = false;
      await repo.record('2026-11-27', 32);
      c.dispose();
      c = open();
      final loaded = await c.read(profileProvider.future);
      expect(loaded.theme, 'dark');
      expect(loaded.level, Level.hard);
      expect(loaded.view(day).habits, {0, 6});
      expect(loaded.view(day).seconds, 75);
      expect(loaded.view(day).points, 80);
      expect(loaded.view(day).elapsed, [75, 0, 0]);
      expect(loaded.view(day).plan.first.game, Game.arithmetic);
      expect(loaded.view('2026-11-27').plan.first.game, Game.writing);
      expect(loaded.streak(DateTime(2026, 11, 28)), 2);
      expect(loaded.streak(DateTime(2026, 11, 29)), 0);
      c.dispose();
    },
  );
  test('Workout credit caps each slot and advances to completion', () async {
    final c = ProviderContainer(
      overrides: [storeProvider.overrideWithValue(MemoryStore())],
    );
    addTearDown(c.dispose);
    await c.read(profileProvider.future);
    for (var i = 0; i < 3; i++) {
      expect(c.read(profileProvider).requireValue.view('day').next, i);
      await c.read(profileProvider.notifier).record('day', 605, slot: i);
    }
    final d = c.read(profileProvider).requireValue.view('day');
    expect(d.next, -1);
    expect(d.workoutSeconds, 1800);
  });
}
