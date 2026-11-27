import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../application/controller.dart';
import '../domain/catalog.dart';
import '../domain/profile.dart';
import 'components.dart';
import 'home.dart';
import 'art.dart';

class HabitsPage extends ConsumerStatefulWidget {
  const HabitsPage(this.profile, this.now, {super.key});
  final Profile profile;
  final DateTime now;
  @override
  ConsumerState<HabitsPage> createState() => _HabitsPageState();
}

class _HabitsPageState extends ConsumerState<HabitsPage> {
  int offset = 0;
  static const icons = [
    Icons.bedtime_outlined,
    Icons.directions_walk,
    Icons.menu_book_outlined,
    Icons.self_improvement,
    Icons.phonelink_off,
    Icons.shield_outlined,
    Icons.water_drop_outlined,
  ];
  @override
  Widget build(BuildContext context) {
    final date = shiftDay(widget.now, offset),
        key = dayKey(date),
        checked = widget.profile.view(key).habits;
    return PageBody(
      children: [
        const PageHeading(
          'Habit tracker',
          sub: 'Check off the habits you practiced today.',
        ),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  IconButton(
                    tooltip: 'Previous day',
                    onPressed: () => setState(() => offset--),
                    icon: const Icon(Icons.chevron_left),
                  ),
                  Expanded(
                    child: Text(
                      '${offset == 0 ? "Today · " : ""}${months[date.month - 1]} ${date.day}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Next day',
                    onPressed: offset == 0
                        ? null
                        : () => setState(() => offset++),
                    icon: const Icon(Icons.chevron_right),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              LinearProgressIndicator(
                value: checked.length / 7,
                borderRadius: BorderRadius.circular(9),
                minHeight: 7,
              ),
              const SizedBox(height: 10),
              Text('${checked.length} of 7 completed'),
            ],
          ),
        ),
        const SectionTitle('Daily habits'),
        for (var i = 0; i < 7; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Panel(
              padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 4),
              child: CheckboxListTile(
                secondary: Icon(icons[i], color: context.colors.primary),
                title: Text(
                  habitNames[i],
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text(habitHints[i]),
                value: checked.contains(i),
                onChanged: (_) => saveAction(
                  context,
                  () => ref.read(profileProvider.notifier).habit(key, i),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class AnalyticsPage extends StatelessWidget {
  const AnalyticsPage(this.profile, this.now, {super.key});
  final Profile profile;
  final DateTime now;
  @override
  Widget build(BuildContext context) {
    final results = profile.results.toList(),
        attempts = results.fold<int>(0, (a, r) => a + r.attempts),
        correct = results.fold<int>(0, (a, r) => a + r.correct);
    final week = List.generate(
      7,
      (i) => profile.view(dayKey(shiftDay(now, -i))),
    );
    final habits = week.fold<int>(0, (n, d) => n + d.habits.length),
        seconds = profile.days.values.fold<int>(0, (n, d) => n + d.seconds);
    final best = <Game, int>{};
    for (final r in results) {
      if (r.points > (best[r.game] ?? -1)) best[r.game] = r.points;
    }
    final reaction = results.map((r) => r.reactionMs).whereType<int>().toList()
      ..sort();
    return PageBody(
      children: [
        const PageHeading(
          'Your progress',
          sub: 'A record of your training on this device.',
        ),
        StatRow([
          ('Games', '${results.length}', '', Icons.sports_esports_outlined),
          (
            'Accuracy',
            attempts == 0 ? '—' : '${(100 * correct / attempts).round()}',
            '%',
            Icons.track_changes,
          ),
          ('Training', '${seconds ~/ 60}', 'min', Icons.timer_outlined),
        ]),
        const SectionTitle('Last 7 days'),
        WeeklyChart(profile, now),
        const SizedBox(height: 12),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Habit completion · ${(habits / 49 * 100).round()}%',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
              LinearProgressIndicator(
                value: habits / 49,
                borderRadius: BorderRadius.circular(8),
              ),
              const SizedBox(height: 8),
              Text('$habits of 49 daily check-ins'),
            ],
          ),
        ),
        const SectionTitle('Personal bests'),
        if (best.isEmpty)
          const Panel(
            child: Text(
              'Complete your first game to see your best score here.',
            ),
          )
        else
          Panel(
            child: Column(
              children: [
                for (final entry in best.entries)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(gameIcon(entry.key)),
                    title: Text(entry.key.title),
                    trailing: Text('${entry.value} pts'),
                  ),
                if (reaction.isNotEmpty)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Fastest reaction'),
                    trailing: Text('${reaction.first} ms'),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class SettingsPage extends ConsumerWidget {
  const SettingsPage(this.profile, {super.key});
  final Profile profile;
  @override
  Widget build(BuildContext context, WidgetRef ref) => PageBody(
    children: [
      const PageHeading('Settings'),
      Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Appearance',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              children: [
                for (final t in ['system', 'light', 'dark'])
                  ChoiceChip(
                    label: Text(t[0].toUpperCase() + t.substring(1)),
                    selected: profile.theme == t,
                    onSelected: (_) => saveAction(
                      context,
                      () => ref.read(profileProvider.notifier).theme(t),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
      const SizedBox(height: 14),
      Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Default difficulty',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
            ),
            const SizedBox(height: 5),
            const Text('You can change the level before each game.'),
            const SizedBox(height: 10),
            Wrap(
              spacing: 7,
              children: [
                for (final l in Level.values)
                  ChoiceChip(
                    label: Text(l.label),
                    selected: profile.level == l,
                    onSelected: (_) => saveAction(
                      context,
                      () => ref.read(profileProvider.notifier).level(l),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
      const SectionTitle('About MindBoost'),
      const Panel(
        child: Row(
          children: [
            BrandMark(),
            SizedBox(width: 14),
            Expanded(
              child: Text(
                'MindBoost 1.0\nYour training and habit history stay on this device.',
              ),
            ),
          ],
        ),
      ),
    ],
  );
}
