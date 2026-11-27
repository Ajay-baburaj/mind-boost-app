import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/catalog.dart';
import '../domain/profile.dart';
import '../data/profile_store.dart';

final storeProvider = Provider<ProfileStore>((_) => LocalProfileStore());
final profileProvider = AsyncNotifierProvider<ProfileController, Profile>(
  ProfileController.new,
);
final dateProvider = StreamProvider<DateTime>((ref) {
  final dates = StreamController<DateTime>();
  DateTime last = DateTime.now();
  dates.add(last);
  final timer = Timer.periodic(const Duration(seconds: 15), (_) {
    final now = DateTime.now();
    if (dayKey(now) != dayKey(last)) {
      last = now;
      dates.add(now);
    }
  });
  ref.onDispose(() {
    timer.cancel();
    dates.close();
  });
  return dates.stream;
});

class ProfileController extends AsyncNotifier<Profile> {
  Future<void> _queue = Future.value();
  @override
  Future<Profile> build() => ref.read(storeProvider).load();
  Future<void> _change(void Function(Profile) mutate) {
    final next = _queue.then((_) async {
      final current = state.requireValue;
      final copy = Profile.fromJson(current.toJson());
      mutate(copy);
      await ref.read(storeProvider).save(copy);
      state = AsyncData(copy);
    });
    _queue = next.catchError((Object _) {});
    return next;
  }

  Future<void> theme(String value) => _change((p) => p.theme = value);
  Future<void> level(Level value) => _change((p) => p.level = value);
  Future<void> habit(String day, int i) => _change((p) {
    final h = p.edit(day).habits;
    if (!h.remove(i)) h.add(i);
  });
  Future<void> plan(String day, List<Slot> slots) => _change((p) {
    if (slots.length != 3 ||
        slots.any((s) => s.minutes < 1) ||
        slots.fold<int>(0, (n, s) => n + s.minutes) != 30) {
      throw StateError('The routine must total 30 minutes.');
    }
    p.template = List.of(slots);
    final d = p.edit(day);
    if (d.workoutSeconds == 0) {
      d.plan.replaceRange(0, d.plan.length, slots);
    }
  });
  Future<void> record(
    String day,
    int seconds, {
    int? slot,
    Result? result,
    String? draftKey,
    Json? draft,
  }) => _change((p) {
    final d = p.edit(day);
    d.seconds += seconds;
    if (slot != null) {
      d.elapsed[slot] = (d.elapsed[slot] + seconds).clamp(
        0,
        d.plan[slot].minutes * 60,
      );
    }
    if (result != null) d.results.add(result);
    if (draftKey != null) {
      if (draft == null) {
        p.drafts.remove(draftKey);
      } else {
        p.drafts[draftKey] = draft;
      }
    }
  });
}
