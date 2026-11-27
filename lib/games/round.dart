import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import '../domain/catalog.dart';
import '../domain/challenges.dart';
import '../domain/profile.dart';
import '../domain/round_rules.dart';
import '../ui/components.dart';

class RoundBoard extends StatefulWidget {
  const RoundBoard({
    super.key,
    required this.game,
    required this.level,
    required this.time,
    required this.preciseTime,
    required this.onFinish,
    this.saved,
    this.onInput,
  });
  final Game game;
  final Level level;
  final ValueNotifier<int> time;
  final int Function() preciseTime;
  final ValueChanged<Result> onFinish;
  final Json? saved;
  final VoidCallback? onInput;
  @override
  State<RoundBoard> createState() => RoundBoardState();
}

class RoundBoardState extends State<RoundBoard> with RoundRules {
  int? activePointer;
  @override
  Game get game => widget.game;
  @override
  Level get level => widget.level;
  @override
  int get elapsedMs => widget.preciseTime();
  @override
  void updateRound(void Function() change) {
    setState(change);
    widget.onInput?.call();
  }

  @override
  void onFinish(Result result) => widget.onFinish(result);
  @override
  void onSignalShown() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && signal && !locked) signaledAt = elapsedMs;
    });
  }

  @override
  void initState() {
    super.initState();
    widget.time.addListener(tick);
    if (widget.saved == null) {
      newTurn();
    } else {
      restore(widget.saved!);
    }
  }

  @override
  void dispose() {
    widget.time.removeListener(tick);
    super.dispose();
  }

  Widget title(String text) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 18),
    child: Text(
      text,
      textAlign: TextAlign.center,
      style: const TextStyle(
        fontWeight: FontWeight.w700,
        fontSize: 22,
        letterSpacing: -.6,
      ),
    ),
  );
  Widget grid(int n, List<Widget> tiles, {double ratio = 1}) {
    return GridView.count(
      physics: const NeverScrollableScrollPhysics(),
      shrinkWrap: true,
      crossAxisCount: n,
      crossAxisSpacing: 6,
      mainAxisSpacing: 6,
      childAspectRatio: ratio,
      children: tiles,
    );
  }

  Widget tile(
    String label,
    VoidCallback? onTap, {
    bool selected = false,
    String? semantic,
  }) {
    return Semantics(
      label: semantic,
      button: true,
      child: Material(
        color: selected
            ? Theme.of(context).colorScheme.primaryContainer
            : Theme.of(context).colorScheme.surfaceContainer,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(13),
          side: BorderSide(color: context.colors.outlineVariant),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(13),
          child: Center(
            child: Text(
              label,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w600),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> board() {
    switch (widget.game) {
      case Game.arithmetic || Game.pattern:
        return [
          title(
            widget.game == Game.pattern
                ? 'Which number comes next?'
                : 'Choose the correct answer',
          ),
          Panel(
            child: Center(
              child: Text(
                choice!.prompt,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: widget.game == Game.pattern ? 25 : 38,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const SizedBox(height: 15),
          grid(2, [
            for (final n in choice!.options)
              tile('$n', locked ? null : () => chooseAnswer(n)),
          ], ratio: 2),
        ];
      case Game.numbers || Game.symbols:
        return [
          title('Find the odd one out'),
          grid(sqrt(hunt!.cells.length).round(), [
            for (var i = 0; i < hunt!.cells.length; i++)
              tile(
                hunt!.cells[i],
                locked ? null : () => findOdd(i),
                selected: locked && i == hunt!.odd,
              ),
          ]),
        ];
      case Game.sequence:
        return [
          title(visible ? 'Memorize this sequence' : 'Enter the sequence'),
          Panel(
            child: Center(
              child: Text(
                visible
                    ? digits.split('').join('  ')
                    : List.generate(
                        digits.length,
                        (i) => i < typed.length ? typed[i] : '·',
                      ).join('  '),
                style: const TextStyle(
                  fontSize: 29,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          if (!visible) ...[
            const SizedBox(height: 16),
            grid(3, [
              for (final key in [
                '1',
                '2',
                '3',
                '4',
                '5',
                '6',
                '7',
                '8',
                '9',
                '⌫',
                '0',
                '✓',
              ])
                tile(
                  key,
                  locked ? null : () => enterDigit(key),
                  semantic: key == '✓'
                      ? 'Submit sequence'
                      : key == '⌫'
                      ? 'Delete last digit'
                      : null,
                ),
            ], ratio: 1.65),
          ],
        ];
      case Game.pairs:
        const marks = ['●', '▲', '◆', '★', '✿', '☀', '♥', '☂'];
        return [
          title('Find every pair'),
          grid(cards.length == 6 ? 3 : 4, [
            for (var i = 0; i < cards.length; i++)
              tile(
                matched.contains(i) || i == first || i == second
                    ? marks[cards[i]]
                    : '?',
                () => flip(i),
                selected: matched.contains(i) || i == first || i == second,
                semantic: 'Card ${i + 1}',
              ),
          ]),
        ];
      case Game.reaction:
        return [
          title('Watch for the signal'),
          Semantics(
            button: true,
            child: Material(
              color: signal && !locked
                  ? const Color(0xffbde49d)
                  : context.colors.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(24),
              child: InkWell(
                borderRadius: BorderRadius.circular(24),
                onTap: locked ? null : react,
                child: SizedBox(
                  height: 220,
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          signal ? Icons.bolt : Icons.hourglass_empty,
                          size: 54,
                          color: signal ? const Color(0xff18472f) : null,
                        ),
                        Text(
                          locked
                              ? note
                              : signal
                              ? 'Tap now'
                              : 'Wait…',
                          style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                            color: signal ? const Color(0xff18472f) : null,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ];
      case Game.sudoku:
        final n = sudoku!.size, box = sqrt(n).toInt();
        return [
          title('Complete the grid'),
          AspectRatio(
            aspectRatio: 1,
            child: Column(
              children: [
                for (var r = 0; r < n; r++)
                  Expanded(
                    child: Row(
                      children: [
                        for (var c = 0; c < n; c++)
                          Expanded(
                            child: Builder(
                              builder: (context) {
                                final i = r * n + c,
                                    filled = cells[i] != 0,
                                    col = context.colors.outlineVariant;
                                return Semantics(
                                  label:
                                      'Row ${r + 1}, column ${c + 1}, ${filled ? cells[i] : "empty"}',
                                  button: !filled,
                                  child: InkWell(
                                    onTap: filled
                                        ? null
                                        : () => setState(() => chosen = i),
                                    child: Container(
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        color: i == chosen
                                            ? context.colors.primaryContainer
                                            : context.colors.surfaceContainer,
                                        border: Border(
                                          left: BorderSide(
                                            color: c % box == 0
                                                ? context.colors.primary
                                                : col,
                                            width: c % box == 0 ? 1.6 : .45,
                                          ),
                                          top: BorderSide(
                                            color: r % box == 0
                                                ? context.colors.primary
                                                : col,
                                            width: r % box == 0 ? 1.6 : .45,
                                          ),
                                          right: BorderSide(
                                            color: c == n - 1
                                                ? context.colors.primary
                                                : col,
                                            width: c == n - 1 ? 1.6 : .2,
                                          ),
                                          bottom: BorderSide(
                                            color: r == n - 1
                                                ? context.colors.primary
                                                : col,
                                            width: r == n - 1 ? 1.6 : .2,
                                          ),
                                        ),
                                      ),
                                      child: Text(
                                        filled ? '${cells[i]}' : '',
                                        style: TextStyle(
                                          fontSize: n == 4 ? 26 : 16,
                                          fontWeight: sudoku!.clues[i] != 0
                                              ? FontWeight.bold
                                              : FontWeight.normal,
                                          color: sudoku!.clues[i] != 0
                                              ? null
                                              : context.colors.primary,
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 5,
            runSpacing: 5,
            children: [
              for (var d = 1; d <= n; d++)
                SizedBox.square(
                  dimension: 48,
                  child: tile('$d', () => enterSudoku(d)),
                ),
            ],
          ),
        ];
      case Game.writing:
        return [
          title('Trace the letter ${letter.name}'),
          Text(
            'Use your left hand · Stroke ${min(strokeIndex + 1, letter.strokes.length)} of ${letter.strokes.length}',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 14),
          LayoutBuilder(
            builder: (context, c) {
              final width = c.maxWidth, height = min(300.0, width);
              Dot point(Offset p) =>
                  Dot((p.dx / width).clamp(0, 1), (p.dy / height).clamp(0, 1));
              return Semantics(
                label: 'Letter ${letter.name} tracing pad',
                child: RawGestureDetector(
                  gestures: {
                    EagerGestureRecognizer:
                        GestureRecognizerFactoryWithHandlers<
                          EagerGestureRecognizer
                        >(EagerGestureRecognizer.new, (_) {}),
                  },
                  child: Listener(
                    behavior: HitTestBehavior.opaque,
                    onPointerDown: locked
                        ? null
                        : (e) => setState(() {
                            activePointer ??= e.pointer;
                            if (activePointer == e.pointer) {
                              ink = [point(e.localPosition)];
                            }
                          }),
                    onPointerMove: locked
                        ? null
                        : (e) {
                            if (activePointer == e.pointer) {
                              setState(() => ink.add(point(e.localPosition)));
                            }
                          },
                    onPointerUp: locked
                        ? null
                        : (e) {
                            if (activePointer == e.pointer) {
                              ink.add(point(e.localPosition));
                              activePointer = null;
                              traceEnd();
                            }
                          },
                    onPointerCancel: (e) {
                      if (activePointer == e.pointer) {
                        setState(() {
                          activePointer = null;
                          ink = [];
                        });
                      }
                    },
                    child: Container(
                      height: height,
                      width: width,
                      decoration: BoxDecoration(
                        color: context.colors.surfaceContainer,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: context.colors.outlineVariant,
                        ),
                      ),
                      child: CustomPaint(
                        painter: TracePainter(
                          letter,
                          strokeIndex,
                          List.of(ink),
                          context.colors,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ];
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      LinearProgressIndicator(
        value: (turn + (finished ? 1 : 0)) / rounds,
        borderRadius: BorderRadius.circular(4),
      ),
      const SizedBox(height: 8),
      Text('Round ${turn + 1} of $rounds', textAlign: TextAlign.center),
      ...board(),
      Padding(
        padding: const EdgeInsets.only(top: 14),
        child: Semantics(
          liveRegion: true,
          child: Text(
            note,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: context.colors.primary,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    ],
  );
}

class TracePainter extends CustomPainter {
  TracePainter(this.letter, this.index, this.ink, this.colors);
  final Letter letter;
  final int index;
  final Stroke ink;
  final ColorScheme colors;
  @override
  void paint(Canvas c, Size size) {
    Offset xy(Dot p) => Offset(p.x * size.width, p.y * size.height);
    void path(Stroke s, Color color, double width) {
      if (s.isEmpty) return;
      final p = Path()..moveTo(xy(s.first).dx, xy(s.first).dy);
      for (final dot in s.skip(1)) {
        p.lineTo(xy(dot).dx, xy(dot).dy);
      }
      c.drawPath(
        p,
        Paint()
          ..color = color
          ..strokeWidth = width
          ..strokeJoin = StrokeJoin.round
          ..strokeCap = StrokeCap.round
          ..style = PaintingStyle.stroke,
      );
    }

    for (var i = 0; i < letter.strokes.length; i++) {
      path(
        letter.strokes[i],
        i < index
            ? colors.primary
            : i == index
            ? colors.secondaryContainer
            : colors.outlineVariant,
        13,
      );
    }
    if (index < letter.strokes.length) {
      final start = xy(letter.strokes[index].first);
      c.drawCircle(start, 11, Paint()..color = colors.primary);
      final tp = TextPainter(
        text: TextSpan(
          text: '${index + 1}',
          style: TextStyle(
            color: colors.onPrimary,
            fontSize: 12,
            fontWeight: FontWeight.bold,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(c, start - Offset(tp.width / 2, tp.height / 2));
    }
    path(ink, colors.primary, 5);
  }

  @override
  bool shouldRepaint(TracePainter old) => true;
}
