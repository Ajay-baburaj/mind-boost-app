import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindboost/application/controller.dart';
import 'package:mindboost/domain/catalog.dart';
import 'package:mindboost/domain/profile.dart';
import 'package:mindboost/games/round.dart';
import 'package:mindboost/main.dart';
import 'domain_test.dart' show MemoryStore;

void main() {
  Future<void> phone(WidgetTester t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
  }

  testWidgets(
    'Navigation, workout editing, pause/exit, settings and saved habits across relaunch',
    (t) async {
      await phone(t);
      final disk = MemoryStore();
      Future<void> launch() async {
        await t.pumpWidget(
          ProviderScope(
            overrides: [storeProvider.overrideWithValue(disk)],
            child: const MindBoost(),
          ),
        );
        await t.pumpAndSettle();
      }

      Future<void> press(String label) async {
        final f = find.text(label).last;
        await t.ensureVisible(f);
        await t.tap(f);
        await t.pumpAndSettle();
      }

      await launch();
      expect(find.text('Daily overview'), findsOneWidget);
      await press('Start workout');
      await press('Customize');
      await t.tap(find.byTooltip('Decrease exercise 1 minutes'));
      await t.pump();
      expect(
        t
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Save plan'),
            )
            .onPressed,
        isNull,
      );
      await t.tap(find.byTooltip('Increase exercise 2 minutes'));
      await t.pump();
      await press('Save plan');
      expect(find.text('0:00 / 9:00'), findsOneWidget);
      await press('Begin circuit');
      await press('Hard');
      await press('Start exercise');
      expect(find.text('Choose the correct answer'), findsOneWidget);
      await t.tap(find.byTooltip('Pause game'));
      await t.pumpAndSettle();
      expect(find.text('Game paused'), findsOneWidget);
      await press('Save time and exit');
      await press('Habits');
      await press('Reading');
      await t.drag(find.byType(ListView), const Offset(0, 700));
      await t.pumpAndSettle();
      expect(find.text('1 of 7 completed'), findsOneWidget);
      await press('Progress');
      expect(find.text('1 of 49 daily check-ins'), findsOneWidget);
      await t.tap(find.byTooltip('Settings'));
      await t.pumpAndSettle();
      await press('Dark');
      await press('Medium');
      await t.pumpWidget(const SizedBox());
      await t.pumpAndSettle();
      await launch();
      final context = t.element(find.text('Daily overview'));
      expect(Theme.of(context).brightness, Brightness.dark);
      await press('Habits');
      expect(find.text('1 of 7 completed'), findsOneWidget);
      await press('Games');
      await press('Logic');
      expect(find.text('Pocket Sudoku'), findsOneWidget);
      await press('Pocket Sudoku');
      expect(
        t
            .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'Medium'))
            .selected,
        isTrue,
      );
      await t.pumpWidget(const SizedBox());
      await t.pumpAndSettle();
    },
  );
  testWidgets(
    'Reopening the app restores an unfinished game with its original difficulty and prompt',
    (t) async {
      await phone(t);
      final disk = MemoryStore();
      Future<void> launch() async {
        await t.pumpWidget(
          ProviderScope(
            overrides: [storeProvider.overrideWithValue(disk)],
            child: const MindBoost(),
          ),
        );
        await t.pumpAndSettle();
      }

      Future<void> press(String text) async {
        final f = find.text(text).last;
        if (f.evaluate().isEmpty) {
          await t.scrollUntilVisible(
            find.text(text),
            180,
            scrollable: find.byType(Scrollable).first,
          );
        }
        await t.ensureVisible(f);
        await t.tap(f);
        await t.pumpAndSettle();
      }

      Future<void> openGame() async {
        await press('Games');
        await press('Quick math');
      }

      await launch();
      await openGame();
      await press('Hard');
      await press('Start game');
      final prompt = t
          .widgetList<Text>(find.byType(Text))
          .map((w) => w.data ?? '')
          .firstWhere((s) => RegExp(r'^\d+ \+ \d+$').hasMatch(s));
      await t.tap(find.byTooltip('Pause game'));
      await t.pumpAndSettle();
      await t.pumpWidget(const SizedBox());
      await t.pumpAndSettle();
      await launch();
      await openGame();
      expect(
        t.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'Hard')).selected,
        isTrue,
      );
      await press('Resume saved round');
      expect(find.text(prompt), findsOneWidget);
      await t.pumpWidget(const SizedBox());
      await t.pumpAndSettle();
    },
  );
  Future<({ValueNotifier<int> time, List<Result> results})> board(
    WidgetTester t,
    Game g,
    Level l,
  ) async {
    final time = ValueNotifier(0), results = <Result>[];
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: RoundBoard(
              game: g,
              level: l,
              time: time,
              preciseTime: () => time.value,
              onFinish: results.add,
            ),
          ),
        ),
      ),
    );
    return (time: time, results: results);
  }

  testWidgets('All nine games render at every difficulty on a narrow phone', (
    t,
  ) async {
    await phone(t);
    t.view.physicalSize = const Size(320, 640);
    for (final g in Game.values) {
      for (final l in Level.values) {
        await t.pumpWidget(const SizedBox());
        await t.pump();
        final b = await board(t, g, l);
        expect(find.byType(RoundBoard), findsOneWidget);
        expect(t.takeException(), isNull, reason: '${g.name}, ${l.name}');
        await t.pumpWidget(const SizedBox());
        b.time.dispose();
      }
    }
  });
  testWidgets(
    'Arithmetic round validates answers and awards the completed score',
    (t) async {
      await phone(t);
      final b = await board(t, Game.arithmetic, Level.easy);
      for (var i = 0; i < 5; i++) {
        final prompt = t
            .widgetList<Text>(find.byType(Text))
            .map((v) => v.data ?? '')
            .firstWhere((s) => RegExp(r'^\d+ [×÷+−] \d+$').hasMatch(s))
            .split(' ');
        final a = int.parse(prompt[0]), n = int.parse(prompt[2]);
        final answer = switch (prompt[1]) {
          '+' => a + n,
          '−' => a - n,
          '×' => a * n,
          _ => a ~/ n,
        };
        await t.tap(find.text('$answer'));
        await t.pump();
        expect(find.text('Correct'), findsOneWidget);
        b.time.value += 1000;
        await t.pump();
      }
      expect(b.results.single.points, 100);
      expect(b.results.single.correct, 5);
    },
  );
  testWidgets('Reaction rejects early taps and records measured latency', (
    t,
  ) async {
    await phone(t);
    final b = await board(t, Game.reaction, Level.hard);
    await t.tap(find.text('Wait…'));
    await t.pump();
    b.time.value += 1000;
    await t.pump();
    for (var i = 0; i < 2; i++) {
      b.time.value += 6000;
      await t.pump();
      b.time.value += 241;
      await t.tap(find.text('Tap now'));
      await t.pump();
      b.time.value += 1000;
      await t.pump();
    }
    final r = b.results.single;
    expect(r.reactionMs, 241);
    expect(r.correct, 2);
    expect(r.attempts, 3);
  });
  testWidgets('Sequence input is checked after the reveal ends', (t) async {
    await phone(t);
    final b = await board(t, Game.sequence, Level.easy);
    for (var i = 0; i < 3; i++) {
      final digits = t
          .widgetList<Text>(find.byType(Text))
          .map((v) => v.data ?? '')
          .firstWhere((s) => RegExp(r'^\d  \d  \d$').hasMatch(s))
          .split('  ');
      b.time.value += 3200;
      await t.pump();
      for (final d in digits) {
        await t.tap(find.text(d).last);
        await t.pump();
      }
      await t.tap(find.text('✓'));
      await t.pump();
      expect(find.text('Correct recall'), findsOneWidget);
      b.time.value += 1000;
      await t.pump();
    }
    expect(b.results.single.correct, 3);
  });
}
