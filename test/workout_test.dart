import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindboost/main.dart';
import 'package:mindboost/application/controller.dart';
import 'package:mindboost/domain/catalog.dart';
import 'package:mindboost/domain/profile.dart';
import 'package:mindboost/games/session.dart';
import 'domain_test.dart' show MemoryStore;

class SimulatedWatch extends Stopwatch {
  Duration active = Duration.zero;
  @override
  Duration get elapsed => active;
  @override
  int get elapsedMilliseconds => active.inMilliseconds;
  @override
  void reset() {
    super.reset();
    active = Duration.zero;
  }

  void advance(int seconds) {
    if (isRunning) active += Duration(seconds: seconds);
  }
}

void main() {
  testWidgets(
    'Active time survives backgrounding and completes the final workout slot exactly once',
    (t) async {
      t.view.physicalSize = const Size(390, 844);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final disk = MemoryStore(),
          seed = Profile(),
          key = dayKey(DateTime.now()),
          watch = SimulatedWatch();
      seed.edit(key)
        ..seconds = 1793
        ..elapsed.setAll(0, [600, 600, 593]);
      await disk.save(seed);
      await t.pumpWidget(
        ProviderScope(
          overrides: [
            storeProvider.overrideWithValue(disk),
            stopwatchFactory.overrideWithValue(() => watch),
          ],
          child: const MindBoost(),
        ),
      );
      await t.pumpAndSettle();
      Future<void> press(String label) async {
        if (find.text(label).evaluate().isEmpty) {
          await t.scrollUntilVisible(
            find.text(label),
            180,
            scrollable: find.byType(Scrollable).first,
          );
        }
        final f = find.text(label).last;
        await t.ensureVisible(f);
        await t.tap(f);
        await t.pumpAndSettle();
      }

      await press('Resume workout');
      await press('Continue circuit');
      await press('Start exercise');
      watch.advance(4);
      await t.pump(const Duration(milliseconds: 80));
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await t.pumpAndSettle();
      watch.advance(30);
      await t.pump(const Duration(seconds: 30));
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await t.pumpAndSettle();
      expect(find.text('Game paused'), findsOneWidget);
      expect((await disk.load()).view(key).workoutSeconds, 1797);
      await press('Resume game');
      watch.advance(4);
      await t.pump(const Duration(milliseconds: 100));
      await t.pumpAndSettle();
      await press('View daily workout');
      expect(find.text('Circuit complete'), findsOneWidget);
      final log = Profile.fromJson(jsonDecode(disk.value!)).view(key);
      expect(log.seconds, 1800);
      expect(log.elapsed, [600, 600, 600]);
      await t.pumpWidget(const SizedBox());
      await t.pumpAndSettle();
    },
  );
}
