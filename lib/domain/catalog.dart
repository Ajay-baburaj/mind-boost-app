enum Level { easy, medium, hard }

extension LevelName on Level {
  String get label => name[0].toUpperCase() + name.substring(1);
}

enum Game {
  arithmetic(
    'Quick math',
    'Mathematics',
    'Calculate the answer and choose the matching tile.',
  ),
  sequence(
    'Sequence recall',
    'Memory',
    'Memorize the digits, then enter them in the same order.',
  ),
  pairs(
    'Pair match',
    'Memory',
    'Turn over two cards at a time and find every matching pair.',
  ),
  numbers(
    'Number hunt',
    'Focus',
    'Scan the board and tap the one number that differs.',
  ),
  symbols(
    'Symbol hunt',
    'Focus',
    'Look closely and tap the one symbol that differs.',
  ),
  pattern(
    'Pattern lab',
    'Logic',
    'Find the rule connecting the numbers and choose the next one.',
  ),
  sudoku(
    'Pocket Sudoku',
    'Logic',
    'Fill the empty squares. Use each digit once in every row, column and outlined box.',
  ),
  reaction(
    'Reaction tap',
    'Reaction',
    'Wait for the green signal, then tap as quickly as you can.',
  ),
  writing(
    'Left-hand lettering',
    'Writing',
    'With your left hand, trace each stroke from the numbered dot along the guide.',
  );

  const Game(this.title, this.family, this.instructions);
  final String title, family, instructions;
}

const habitNames = [
  'Sleep schedule',
  'Morning exercise',
  'Reading',
  'Meditation',
  'Reduced social media',
  'Pornography habit management',
  'Water intake',
];
const habitHints = [
  'Keep your chosen bedtime and wake time',
  'Move your body this morning',
  'Make time for a few pages',
  'Take a quiet moment to breathe',
  'Stay within your screen-time goal',
  'Follow your personal goal for today',
  'Reach your daily hydration goal',
];
const messages = [
  'Give one small task your full attention.',
  'A few focused minutes can be a good place to start.',
  'Take a breath between challenges.',
  'Practice at a pace that feels right today.',
  'Let curiosity lead your next round.',
  'Return to a favorite, or try something new.',
  'Make a little room for practice today.',
];

String dayKey(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
DateTime shiftDay(DateTime d, int by) => DateTime(d.year, d.month, d.day + by);
String clock(int seconds) =>
    '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const months = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];
