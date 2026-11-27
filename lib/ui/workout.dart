import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../application/controller.dart';
import '../domain/catalog.dart';
import '../domain/profile.dart';
import 'components.dart';
import 'art.dart';

class WorkoutPage extends ConsumerWidget {
  const WorkoutPage(this.profile, this.now, {super.key});
  final Profile profile;
  final DateTime now;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final key = dayKey(now),
        day = profile.view(key),
        next = day.next,
        finished = next < 0;
    return PageBody(
      children: [
        PageHeading(
          finished ? 'Circuit complete' : 'Daily workout',
          sub: finished
              ? 'You trained for all 30 minutes today.'
              : 'Three exercises, 30 minutes. Work at your own pace.',
        ),
        Panel(
          child: Row(
            children: [
              Ring(day.workoutSeconds / 1800),
              const SizedBox(width: 22),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      finished ? 'Workout complete' : 'Today’s circuit',
                      style: const TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text('${clock(day.workoutSeconds)} of 30:00'),
                    const SizedBox(height: 4),
                    Text(
                      '${day.elapsed.asMap().entries.where((e) => e.value >= day.plan[e.key].minutes * 60).length} of 3 exercises complete',
                      style: TextStyle(
                        fontSize: 12,
                        color: context.colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        SectionTitle(
          'Exercise plan',
          action: 'Customize',
          onTap: () => showDialog(
            context: context,
            builder: (_) => PlanEditor(
              day: key,
              slots: day.workoutSeconds == 0 ? day.plan : profile.template,
              started: day.workoutSeconds > 0,
            ),
          ),
        ),
        for (var i = 0; i < day.plan.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 9),
            child: Panel(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  CircleAvatar(
                    backgroundColor: gameTint(day.plan[i].game),
                    foregroundColor: ink,
                    child: Icon(gameIcon(day.plan[i].game)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          day.plan[i].game.title,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 16,
                          ),
                        ),
                        Text(
                          '${clock(day.elapsed[i])} / ${day.plan[i].minutes}:00',
                          style: TextStyle(
                            fontSize: 13,
                            color: context.colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    day.elapsed[i] >= day.plan[i].minutes * 60
                        ? Icons.check_circle_rounded
                        : i == next
                        ? Icons.play_circle_outline
                        : Icons.schedule_outlined,
                    color: context.colors.primary,
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: () => finished
              ? context.go('/analytics')
              : context.push(
                  '/play/${day.plan[next].game.name}?slot=$next&day=$key',
                ),
          icon: Icon(finished ? Icons.insights : Icons.play_arrow_rounded),
          label: Text(
            finished
                ? 'View progress'
                : day.workoutSeconds == 0
                ? 'Begin circuit'
                : 'Continue circuit',
          ),
        ),
        if (!finished)
          const Padding(
            padding: EdgeInsets.fromLTRB(5, 14, 5, 0),
            child: Text(
              'Only active game time counts. You can pause and return later.',
              textAlign: TextAlign.center,
            ),
          ),
      ],
    );
  }
}

class PlanEditor extends ConsumerStatefulWidget {
  const PlanEditor({
    super.key,
    required this.day,
    required this.slots,
    required this.started,
  });
  final String day;
  final List<Slot> slots;
  final bool started;
  @override
  ConsumerState<PlanEditor> createState() => _PlanEditorState();
}

class _PlanEditorState extends ConsumerState<PlanEditor> {
  late final List<Slot> slots = List.of(widget.slots);
  bool saving = false;
  @override
  Widget build(BuildContext context) {
    final total = slots.fold<int>(0, (a, b) => a + b.minutes);
    return AlertDialog(
      title: const Text('Customize circuit'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.started
                  ? 'Your current circuit is in progress. Changes apply to future days.'
                  : 'Choose three games and divide 30 minutes between them.',
            ),
            for (var i = 0; i < 3; i++) ...[
              const SizedBox(height: 12),
              DropdownButtonFormField<Game>(
                initialValue: slots[i].game,
                isExpanded: true,
                decoration: InputDecoration(labelText: 'Exercise ${i + 1}'),
                items: Game.values
                    .map(
                      (g) => DropdownMenuItem(value: g, child: Text(g.title)),
                    )
                    .toList(),
                onChanged: saving
                    ? null
                    : (g) =>
                          setState(() => slots[i] = Slot(g!, slots[i].minutes)),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  IconButton(
                    tooltip: 'Decrease exercise ${i + 1} minutes',
                    onPressed: slots[i].minutes <= 1 || saving
                        ? null
                        : () => setState(
                            () => slots[i] = Slot(
                              slots[i].game,
                              slots[i].minutes - 1,
                            ),
                          ),
                    icon: const Icon(Icons.remove),
                  ),
                  Text('${slots[i].minutes} min'),
                  IconButton(
                    tooltip: 'Increase exercise ${i + 1} minutes',
                    onPressed: slots[i].minutes >= 28 || saving
                        ? null
                        : () => setState(
                            () => slots[i] = Slot(
                              slots[i].game,
                              slots[i].minutes + 1,
                            ),
                          ),
                    icon: const Icon(Icons.add),
                  ),
                ],
              ),
            ],
            Text(
              'Total $total / 30 minutes',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: total == 30
                    ? context.colors.primary
                    : context.colors.error,
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: saving ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: saving || total != 30
              ? null
              : () async {
                  setState(() => saving = true);
                  final ok = await saveAction(
                    context,
                    () => ref
                        .read(profileProvider.notifier)
                        .plan(widget.day, slots),
                  );
                  if (!context.mounted) return;
                  if (ok) {
                    Navigator.pop(context);
                  } else {
                    setState(() => saving = false);
                  }
                },
          child: const Text('Save plan'),
        ),
      ],
    );
  }
}
