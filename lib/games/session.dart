import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../domain/catalog.dart';
import '../domain/profile.dart';
import '../application/controller.dart';
import '../ui/components.dart';
import '../ui/art.dart';
import 'round.dart';

final stopwatchFactory = Provider<Stopwatch Function()>((_) => Stopwatch.new);

enum Phase { ready, active, paused, saving, result, interval, expired, failed }

class GameSession extends ConsumerStatefulWidget {
  const GameSession(this.game, {super.key, this.slot, this.workoutDay});
  final Game game;
  final int? slot;
  final String? workoutDay;
  @override
  ConsumerState<GameSession> createState() => _GameSessionState();
}

class _GameSessionState extends ConsumerState<GameSession>
    with WidgetsBindingObserver {
  late Level level;
  late String day;
  late final Stopwatch watch;
  final time = ValueNotifier(0);
  Phase phase = Phase.ready;
  int credited = 0, budget = 0, displaySecond = 0;
  bool background = false, leaving = false;
  Result? result;
  Phase retryTarget = Phase.paused;
  Timer? timer;
  Timer? inputSave;
  GlobalKey<RoundBoardState> boardKey = GlobalKey();
  Json? savedRound;
  String get draftKey => workout
      ? 'workout:${widget.slot}:${widget.game.name}'
      : 'practice:${widget.game.name}';
  void queueInputSave() {
    inputSave?.cancel();
    inputSave = Timer(const Duration(milliseconds: 180), checkpoint);
  }

  void checkpoint() {
    if (phase != Phase.active) return;
    unawaited(
      flush().catchError((Object _) {
        if (mounted && phase == Phase.active) {
          watch.stop();
          setState(() {
            phase = Phase.failed;
            retryTarget = Phase.paused;
          });
        }
      }),
    );
  }

  Future<void> writes = Future.value();
  bool get workout => widget.slot != null;
  @override
  void initState() {
    super.initState();
    watch = ref.read(stopwatchFactory)();
    WidgetsBinding.instance.addObserver(this);
    day = widget.workoutDay ?? dayKey(DateTime.now());
    final profile = ref.read(profileProvider).requireValue;
    savedRound = profile.drafts[draftKey];
    if (workout && savedRound?['day'] != day) savedRound = null;
    level = savedRound == null
        ? profile.level
        : Level.values.byName(savedRound!['level']);
    timer = Timer.periodic(const Duration(milliseconds: 32), (_) => tick());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    timer?.cancel();
    inputSave?.cancel();
    watch.stop();
    time.dispose();
    super.dispose();
  }

  Future<void> flush({Result? completed, bool clearDraft = false}) {
    final snapshot = clearDraft ? null : boardKey.currentState?.snapshot();
    if (snapshot != null) snapshot['day'] = day;
    final target = workout
        ? min(budget, watch.elapsed.inSeconds)
        : watch.elapsed.inSeconds;
    final controller = ref.read(profileProvider.notifier);
    final op = writes.then((_) async {
      final delta = max(0, target - credited);
      if (delta == 0 && completed == null && snapshot == null && !clearDraft) {
        return;
      }
      await controller.record(
        day,
        delta,
        slot: widget.slot,
        result: completed,
        draftKey: draftKey,
        draft: snapshot,
      );
      credited += delta;
    });
    writes = op.catchError((Object _) {});
    return op;
  }

  Future<void> transition(Phase dest, {Result? completed}) async {
    inputSave?.cancel();
    watch.stop();
    setState(() {
      phase = Phase.saving;
      if (completed != null) result = completed;
      retryTarget = dest;
    });
    try {
      await flush(completed: completed, clearDraft: dest != Phase.paused);
      if (mounted) setState(() => phase = dest);
    } catch (_) {
      if (mounted) setState(() => phase = Phase.failed);
    }
  }

  bool currentSlot() {
    if (!workout) return true;
    final d = ref.read(profileProvider).requireValue.view(day);
    return d.next == widget.slot && d.plan[widget.slot!].game == widget.game;
  }

  void start() {
    if (background) return;
    if (day != dayKey(DateTime.now()) || !currentSlot()) {
      setState(() => phase = Phase.expired);
      return;
    }
    if (workout) {
      final d = ref.read(profileProvider).requireValue.view(day);
      budget = d.plan[widget.slot!].minutes * 60 - d.elapsed[widget.slot!];
    }
    watch.reset();
    time.value = 0;
    credited = 0;
    if (phase != Phase.ready || savedRound?['level'] != level.name) {
      savedRound = null;
    }
    boardKey = GlobalKey();
    displaySecond = 0;
    result = null;
    setState(() => phase = Phase.active);
    watch.start();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && phase == Phase.active) queueInputSave();
    });
  }

  void tick() {
    if (phase != Phase.active || background || leaving) return;
    if (dayKey(DateTime.now()) != day) {
      unawaited(transition(Phase.expired));
      return;
    }
    final sec = watch.elapsed.inSeconds;
    if (workout && sec >= budget) {
      unawaited(transition(Phase.interval));
      return;
    }
    time.value = watch.elapsedMilliseconds;
    if (phase != Phase.active) return;
    if (sec != displaySecond) {
      setState(() => displaySecond = sec);
      if (sec - credited >= 4 && sec % 4 == 0) {
        checkpoint();
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    background = state != AppLifecycleState.resumed;
    if (background && phase == Phase.active) {
      unawaited(transition(Phase.paused));
    }
  }

  void resume() {
    if (background) return;
    if (dayKey(DateTime.now()) != day) {
      setState(() => phase = Phase.expired);
      return;
    }
    watch.start();
    setState(() => phase = Phase.active);
  }

  void back() {
    if (phase == Phase.saving || leaving) return;
    if (phase == Phase.active) {
      unawaited(transition(Phase.paused));
      return;
    }
    if (phase == Phase.failed) return;
    leaving = true;
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(workout ? '/workout' : '/games');
    }
  }

  void finish(Result r) => unawaited(transition(Phase.result, completed: r));
  Widget button(
    String label,
    VoidCallback onPressed, [
    IconData icon = Icons.play_arrow_rounded,
  ]) => FilledButton.icon(
    onPressed: onPressed,
    icon: Icon(icon),
    label: Text(label),
  );
  List<Widget> contents(BuildContext context) {
    final game = widget.game;
    switch (phase) {
      case Phase.ready:
        return [
          ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: GameArt(game, height: 165),
          ),
          const SizedBox(height: 22),
          PageHeading(game.title, sub: game.instructions),
          const Text(
            'Difficulty',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              for (final l in Level.values)
                ChoiceChip(
                  label: Text(l.label),
                  selected: l == level,
                  onSelected: (_) => setState(() => level = l),
                ),
            ],
          ),
          const SizedBox(height: 24),
          button(
            savedRound != null && savedRound!['level'] == level.name
                ? 'Resume saved round'
                : workout
                ? 'Start exercise'
                : 'Start game',
            start,
          ),
          if (savedRound != null && savedRound!['level'] == level.name)
            TextButton(
              onPressed: () {
                savedRound = null;
                start();
              },
              child: const Text('Start fresh round'),
            ),
        ];
      case Phase.active || Phase.paused || Phase.saving || Phase.failed:
        return [
          Row(
            children: [
              Expanded(
                child: Text(
                  game.title,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (phase == Phase.active)
                IconButton(
                  tooltip: 'Pause game',
                  onPressed: () => transition(Phase.paused),
                  icon: const Icon(Icons.pause_circle_outline),
                ),
            ],
          ),
          Text(
            '${level.label}  ·  ${workout ? "${clock(max(0, budget - displaySecond))} remaining" : clock(displaySecond)}',
          ),
          const SizedBox(height: 20),
          // Preserve the board, open cards and partial input while paused.
          Offstage(
            offstage: phase != Phase.active,
            child: RoundBoard(
              key: boardKey,
              saved: savedRound,
              onInput: queueInputSave,
              game: game,
              level: level,
              time: time,
              preciseTime: () => watch.elapsedMilliseconds,
              onFinish: finish,
            ),
          ),
          if (phase == Phase.paused) ...[
            const Panel(
              child: Text('Game paused', textAlign: TextAlign.center),
            ),
            const SizedBox(height: 16),
            button('Resume game', resume),
            TextButton(
              onPressed: back,
              child: const Text('Save time and exit'),
            ),
          ],
          if (phase == Phase.saving)
            const Center(child: CircularProgressIndicator()),
          if (phase == Phase.failed) ...[
            const Panel(
              child: Text(
                'Your latest progress could not be saved. Check device storage and try again.',
              ),
            ),
            const SizedBox(height: 16),
            button(
              'Retry save',
              () => transition(
                retryTarget,
                completed: retryTarget == Phase.result ? result : null,
              ),
              Icons.refresh,
            ),
          ],
        ];
      case Phase.result:
        final r = result!;
        return [
          const SizedBox(height: 20),
          const Icon(Icons.workspace_premium_outlined, size: 62),
          const SizedBox(height: 16),
          const Center(
            child: Text(
              'Round complete',
              style: TextStyle(fontSize: 29, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(height: 24),
          Panel(
            child: Column(
              children: [
                Text(
                  '${r.points} pts',
                  style: const TextStyle(
                    fontSize: 40,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text('${r.correct} correct / ${r.attempts} attempts'),
                if (r.reactionMs != null)
                  Text('Fastest tap · ${r.reactionMs} ms'),
                const SizedBox(height: 8),
                Text('${game.title} · ${level.label}'),
              ],
            ),
          ),
          const SizedBox(height: 20),
          if (workout && !currentSlot())
            button(
              'View circuit',
              () => context.go('/workout'),
              Icons.check_circle_outline,
            )
          else
            button(workout ? 'Continue exercise' : 'Play again', start),
          TextButton(
            onPressed: back,
            child: Text(workout ? 'Return to workout' : 'Back to games'),
          ),
        ];
      case Phase.interval || Phase.expired:
        return [
          const SizedBox(height: 32),
          const Icon(Icons.check_circle_outline, size: 68),
          const SizedBox(height: 22),
          PageHeading(
            phase == Phase.expired ? 'Session ended' : 'Exercise complete',
            sub: phase == Phase.expired
                ? 'Open today’s plan to start a new session.'
                : 'Your active time has been saved.',
          ),
          button(
            workout ? 'View daily workout' : 'Game library',
            () => context.go(workout ? '/workout' : '/games'),
            Icons.arrow_forward,
          ),
        ];
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop:
        phase != Phase.active && phase != Phase.saving && phase != Phase.failed,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) back();
    },
    child: Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: back,
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back),
        ),
        title: Text(workout ? 'Daily workout' : widget.game.family),
      ),
      body: SafeArea(child: PageBody(children: contents(context))),
    ),
  );
}
