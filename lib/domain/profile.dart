import 'catalog.dart';

typedef Json = Map<String, dynamic>;

class Slot {
  final Game game;
  final int minutes;
  const Slot(this.game, this.minutes);
  Json toJson() => {'game': game.name, 'minutes': minutes};
  factory Slot.fromJson(Json j) =>
      Slot(Game.values.byName(j['game']), j['minutes'] as int);
}

const initialPlan = [
  Slot(Game.arithmetic, 10),
  Slot(Game.sequence, 10),
  Slot(Game.numbers, 10),
];

class Result {
  final Game game;
  final Level level;
  final int correct, attempts, points;
  final int? reactionMs;
  const Result(
    this.game,
    this.level,
    this.correct,
    this.attempts,
    this.points, {
    this.reactionMs,
  });
  Json toJson() => {
    'game': game.name,
    'level': level.name,
    'correct': correct,
    'attempts': attempts,
    'points': points,
    'ms': reactionMs,
  };
  factory Result.fromJson(Json j) => Result(
    Game.values.byName(j['game']),
    Level.values.byName(j['level']),
    j['correct'],
    j['attempts'],
    j['points'],
    reactionMs: j['ms'],
  );
}

class DayLog {
  int seconds;
  final List<Result> results;
  final Set<int> habits;
  final List<Slot> plan;
  final List<int> elapsed;
  DayLog(List<Slot> template)
    : seconds = 0,
      results = [],
      habits = {},
      plan = List.of(template),
      elapsed = List.filled(template.length, 0);
  int get workoutSeconds => elapsed.fold(0, (a, b) => a + b);
  int get points => results.fold(0, (a, b) => a + b.points);
  int get next => List.generate(
    plan.length,
    (i) => i,
  ).indexWhere((i) => elapsed[i] < plan[i].minutes * 60);
  Json toJson() => {
    'seconds': seconds,
    'results': results.map((r) => r.toJson()).toList(),
    'habits': habits.toList(),
    'plan': plan.map((s) => s.toJson()).toList(),
    'elapsed': elapsed,
  };
  DayLog.fromJson(Json j)
    : seconds = j['seconds'],
      results = (j['results'] as List).map((r) => Result.fromJson(r)).toList(),
      habits = Set<int>.from(j['habits']),
      plan = (j['plan'] as List).map((s) => Slot.fromJson(s)).toList(),
      elapsed = List<int>.from(j['elapsed']) {
    if (plan.length != 3 ||
        elapsed.length != 3 ||
        plan.any((s) => s.minutes <= 0) ||
        plan.fold<int>(0, (a, b) => a + b.minutes) != 30 ||
        List.generate(
          3,
          (i) => i,
        ).any((i) => elapsed[i] < 0 || elapsed[i] > plan[i].minutes * 60)) {
      throw const FormatException('Invalid workout');
    }
  }
}

class Profile {
  String theme = 'system';
  Level level = Level.easy;
  List<Slot> template = List.of(initialPlan);
  Map<String, DayLog> days = {};
  Map<String, Json> drafts = {};
  DayLog view(String key) => days[key] ?? DayLog(template);
  DayLog edit(String key) => days.putIfAbsent(key, () => DayLog(template));
  int streak(DateTime date) {
    var cursor = date;
    bool trained(DateTime d) =>
        (days[dayKey(d)]?.results.isNotEmpty ?? false) ||
        (days[dayKey(d)]?.seconds ?? 0) > 0;
    if (!trained(cursor)) cursor = shiftDay(cursor, -1);
    var n = 0;
    while (trained(cursor)) {
      n++;
      cursor = shiftDay(cursor, -1);
    }
    return n;
  }

  Iterable<Result> get results => days.values.expand((d) => d.results);
  Json toJson() => {
    'version': 1,
    'drafts': drafts,
    'theme': theme,
    'level': level.name,
    'template': template.map((s) => s.toJson()).toList(),
    'days': days.map((k, v) => MapEntry(k, v.toJson())),
  };
  Profile();
  Profile.fromJson(Json j) {
    if (j['version'] != 1) {
      throw const FormatException('Unsupported save version');
    }
    drafts = Map<String, Json>.from(j['drafts'] ?? {});
    theme = j['theme'];
    level = Level.values.byName(j['level']);
    template = (j['template'] as List).map((s) => Slot.fromJson(s)).toList();
    if (!['system', 'light', 'dark'].contains(theme) ||
        template.length != 3 ||
        template.any((s) => s.minutes < 1) ||
        template.fold<int>(0, (n, s) => n + s.minutes) != 30) {
      throw const FormatException('Invalid settings');
    }
    days = (j['days'] as Json).map((k, v) => MapEntry(k, DayLog.fromJson(v)));
  }
}
