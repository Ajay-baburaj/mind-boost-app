import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../domain/catalog.dart';
import '../domain/profile.dart';
import 'art.dart';

extension UI on BuildContext {
  ColorScheme get colors => Theme.of(this).colorScheme;
  bool get dark => Theme.of(this).brightness == Brightness.dark;
}

ThemeData appTheme(Brightness b) {
  final dark = b == Brightness.dark;
  final scheme = ColorScheme.fromSeed(seedColor: forest, brightness: b)
      .copyWith(
        primary: dark ? lime : forest,
        onPrimary: dark ? ink : Colors.white,
        surface: dark ? const Color(0xff151f1b) : const Color(0xfff8f9f4),
        surfaceContainer: dark ? const Color(0xff21302a) : Colors.white,
        outlineVariant: dark
            ? const Color(0xff3a4942)
            : const Color(0xffdfe5db),
        onSurface: dark ? const Color(0xffedf2e9) : ink,
      );
  return ThemeData(
    fontFamily: 'DM Sans',
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: scheme.surface,
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: scheme.surfaceContainer,
      indicatorColor: dark ? forest : const Color(0xffe0edcf),
      height: 66,
      labelTextStyle: WidgetStateProperty.all(
        const TextStyle(
          fontFamily: 'DM Sans',
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 48),
        textStyle: const TextStyle(
          fontFamily: 'DM Sans',
          fontSize: 14,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
    dividerColor: scheme.outlineVariant,
  );
}

class Panel extends StatelessWidget {
  const Panel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.color,
  });
  final Widget child;
  final EdgeInsets padding;
  final Color? color;
  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(
      color: color ?? context.colors.surfaceContainer,
      borderRadius: BorderRadius.circular(22),
      border: Border.all(color: context.colors.outlineVariant),
    ),
    child: child,
  );
}

class PageBody extends StatelessWidget {
  const PageBody({super.key, required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 800),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
        children: children,
      ),
    ),
  );
}

class PageHeading extends StatelessWidget {
  const PageHeading(this.title, {super.key, this.sub});
  final String title;
  final String? sub;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 22),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 32,
            height: 1.13,
            letterSpacing: -1.4,
            fontWeight: FontWeight.w800,
          ),
        ),
        if (sub != null)
          Padding(
            padding: const EdgeInsets.only(top: 7),
            child: Text(
              sub!,
              style: TextStyle(
                color: context.colors.onSurfaceVariant,
                height: 1.4,
              ),
            ),
          ),
      ],
    ),
  );
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.title, {super.key, this.action, this.onTap});
  final String title;
  final String? action;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 22, bottom: 12),
    child: Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              letterSpacing: -.6,
            ),
          ),
        ),
        if (action != null) TextButton(onPressed: onTap, child: Text(action!)),
      ],
    ),
  );
}

class Ring extends StatelessWidget {
  const Ring(this.value, {super.key, this.size = 96});
  final double value, size;
  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Workout progress',
    value: '${(value * 100).round()} percent',
    child: SizedBox.square(
      dimension: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox.expand(
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: value),
              duration: const Duration(milliseconds: 350),
              builder: (_, v, _) => CircularProgressIndicator(
                value: v,
                strokeWidth: 7,
                strokeCap: StrokeCap.round,
                backgroundColor: context.colors.outlineVariant,
              ),
            ),
          ),
          Text(
            '${(value * 100).floor()}%',
            style: TextStyle(fontSize: size * .23, fontWeight: FontWeight.w800),
          ),
        ],
      ),
    ),
  );
}

class WeeklyChart extends StatelessWidget {
  const WeeklyChart(this.profile, this.now, {super.key});
  final Profile profile;
  final DateTime now;
  @override
  Widget build(BuildContext context) {
    final days = List.generate(7, (i) => shiftDay(now, i - 6));
    final pts = days.map((d) => profile.view(dayKey(d)).points).toList();
    final peak = pts.reduce((a, b) => a > b ? a : b),
        total = pts.fold(0, (a, b) => a + b);
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.insights_rounded, size: 19),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Training points',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              Text(
                '$total pts',
                style: TextStyle(
                  color: context.colors.primary,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          Semantics(
            label: [
              for (var i = 0; i < 7; i++)
                '${weekdays[days[i].weekday - 1]} ${pts[i]} points',
            ].join(', '),
            child: SizedBox(
              height: 102,
              child: BarChart(
                BarChartData(
                  minY: 0,
                  maxY: peak == 0 ? 100 : (peak * 1.15),
                  borderData: FlBorderData(show: false),
                  barTouchData: BarTouchData(enabled: false),
                  titlesData: const FlTitlesData(show: false),
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    horizontalInterval: peak == 0 ? 50 : peak * .575,
                    getDrawingHorizontalLine: (_) => FlLine(
                      color: context.colors.outlineVariant,
                      strokeWidth: 1,
                      dashArray: [3, 5],
                    ),
                  ),
                  barGroups: List.generate(
                    7,
                    (i) => BarChartGroupData(
                      x: i,
                      barRods: [
                        BarChartRodData(
                          toY: pts[i].toDouble(),
                          width: 18,
                          color: i == 6
                              ? context.colors.primary
                              : const Color(0xffada0cc),
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(6),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          Row(
            children: days
                .map(
                  (d) => Expanded(
                    child: Center(
                      child: Text(
                        weekdays[d.weekday - 1],
                        style: TextStyle(
                          fontSize: 11,
                          color: context.colors.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
          if (total == 0)
            const Padding(
              padding: EdgeInsets.only(top: 14),
              child: Text(
                'Finish a round to add your first points.',
                style: TextStyle(fontSize: 13),
              ),
            ),
        ],
      ),
    );
  }
}

Future<bool> saveAction(
  BuildContext context,
  Future<void> Function() fn,
) async {
  try {
    await fn();
    return true;
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Could not save on this device. Check free space and try again.',
          ),
        ),
      );
    }
    return false;
  }
}
