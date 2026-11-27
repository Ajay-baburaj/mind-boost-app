import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../domain/catalog.dart';
import '../domain/profile.dart';
import 'components.dart';
import 'art.dart';

class HomePage extends StatelessWidget {
  const HomePage(this.profile, this.now, {super.key});
  final Profile profile;
  final DateTime now;
  @override
  Widget build(BuildContext context) {
    final today = profile.view(dayKey(now)),
        done = today.workoutSeconds >= 1800;
    final rec = [
      Game.arithmetic,
      Game.sequence,
      Game.symbols,
      Game.pattern,
      Game.reaction,
      Game.writing,
    ];
    // Favor under-practiced games, with a stable order when just starting.
    final ranked = [...rec]
      ..sort((a, b) {
        final diff =
            profile.results.where((r) => r.game == a).length -
            profile.results.where((r) => r.game == b).length;
        return diff == 0 ? rec.indexOf(a) - rec.indexOf(b) : diff;
      });
    return PageBody(
      children: [
        Text(
          '${weekdays[now.weekday - 1]} · ${months[now.month - 1]} ${now.day}'
              .toUpperCase(),
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.8,
            color: context.colors.primary,
          ),
        ),
        const SizedBox(height: 8),
        const PageHeading('Daily overview'),
        Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: const LinearGradient(
              colors: [Color(0xff183f31), Color(0xff245842)],
              begin: Alignment.bottomLeft,
              end: Alignment.topRight,
            ),
          ),
          child: Stack(
            children: [
              Positioned(
                right: -4,
                top: 9,
                bottom: 30,
                child: SizedBox(
                  width: 150,
                  child: CustomPaint(painter: const OrbitArt()),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.timelapse_rounded, color: lime, size: 14),
                        SizedBox(width: 6),
                        Text(
                          'DAILY WORKOUT',
                          style: TextStyle(
                            color: lime,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.8,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 13),
                    const FractionallySizedBox(
                      widthFactor: .66,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Your daily\ncircuit',
                        style: TextStyle(
                          fontSize: 32,
                          height: 1.05,
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -1.4,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      '30 min  ·  3 exercises',
                      style: TextStyle(fontSize: 13, color: Color(0xffdeeadb)),
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: lime,
                        foregroundColor: ink,
                      ),
                      onPressed: () => context.go('/workout'),
                      icon: Icon(
                        done ? Icons.check_rounded : Icons.play_arrow_rounded,
                        size: 20,
                      ),
                      label: Text(
                        done
                            ? 'View workout'
                            : today.workoutSeconds > 0
                            ? 'Resume workout'
                            : 'Start workout',
                      ),
                    ),
                    const SizedBox(height: 18),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(5),
                      child: LinearProgressIndicator(
                        value: today.workoutSeconds / 1800,
                        minHeight: 4,
                        color: lime,
                        backgroundColor: Colors.white24,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      '${clock(today.workoutSeconds)} / 30:00',
                      style: const TextStyle(
                        color: Color(0xffdeeadb),
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SectionTitle('Today’s stats'),
        StatRow([
          ('Score', '${today.points}', 'pts', Icons.bubble_chart_outlined),
          (
            'Streak',
            '${profile.streak(now)}',
            'days',
            Icons.local_fire_department_outlined,
          ),
          ('Training', '${today.seconds ~/ 60}', 'min', Icons.schedule_rounded),
        ]),
        SectionTitle(
          'Recommended',
          action: 'All games',
          onTap: () => context.go('/games'),
        ),
        GameGrid(games: ranked.take(2).toList()),
        const SectionTitle('Weekly progress'),
        WeeklyChart(profile, now),
        const SizedBox(height: 16),
        Panel(
          child: Row(
            children: [
              Icon(Icons.spa_outlined, color: context.colors.primary),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  messages[now.weekday - 1],
                  style: const TextStyle(fontStyle: FontStyle.italic),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

typedef Stat = (String, String, String, IconData);

class StatRow extends StatelessWidget {
  final List<Stat> items;
  const StatRow(this.items, {super.key});
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      final wide =
          c.maxWidth >= 300 && MediaQuery.textScalerOf(context).scale(14) < 21;
      final cards = List.generate(items.length, (i) {
        final (title, value, unit, icon) = items[i];
        return Panel(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: context.colors.primary, size: 20),
              const SizedBox(height: 8),
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.end,
                spacing: 3,
                children: [
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 23,
                      height: 1.2,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  if (unit.isNotEmpty)
                    Text(unit, style: const TextStyle(fontSize: 11)),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                title,
                style: TextStyle(
                  color: context.colors.onSurfaceVariant,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        );
      });
      return wide
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (int i = 0; i < cards.length; i++) ...[
                  if (i > 0) const SizedBox(width: 8),
                  Expanded(child: cards[i]),
                ],
              ],
            )
          : Wrap(spacing: 8, runSpacing: 8, children: cards);
    },
  );
}

class GameGrid extends StatelessWidget {
  const GameGrid({super.key, required this.games});
  final List<Game> games;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      final cols = c.maxWidth > 630
          ? 3
          : c.maxWidth < 270
          ? 1
          : 2;
      return Wrap(
        spacing: 12,
        runSpacing: 12,
        children: games
            .map(
              (g) => SizedBox(
                width: (c.maxWidth - 12 * (cols - 1)) / cols,
                child: Material(
                  color: context.colors.surfaceContainer,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                    side: BorderSide(color: context.colors.outlineVariant),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => context.push('/play/${g.name}'),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        GameArt(g),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(12, 12, 12, 14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                g.family.toUpperCase(),
                                style: TextStyle(
                                  fontSize: 9,
                                  letterSpacing: 1.35,
                                  color: context.colors.primary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                g.title,
                                style: const TextStyle(
                                  fontSize: 17,
                                  height: 1.15,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -.45,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            )
            .toList(),
      );
    },
  );
}

class GamesPage extends StatefulWidget {
  const GamesPage({super.key});
  @override
  State<GamesPage> createState() => _GamesPageState();
}

class _GamesPageState extends State<GamesPage> {
  String category = 'All';
  @override
  Widget build(BuildContext context) => PageBody(
    children: [
      const PageHeading(
        'Game library',
        sub: 'Choose an exercise and set your difficulty.',
      ),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (final family in [
              'All',
              ...Game.values.map((e) => e.family).toSet(),
            ])
              Padding(
                padding: const EdgeInsets.only(right: 7),
                child: ChoiceChip(
                  showCheckmark: false,
                  label: Text(family),
                  selected: category == family,
                  onSelected: (_) => setState(() => category = family),
                ),
              ),
          ],
        ),
      ),
      const SizedBox(height: 18),
      GameGrid(
        games: Game.values
            .where((g) => category == 'All' || g.family == category)
            .toList(),
      ),
    ],
  );
}
