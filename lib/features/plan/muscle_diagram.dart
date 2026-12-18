import 'package:flutter/material.dart' hide Text;
import 'package:crossgym/core/i18n.dart';
import 'package:path_drawing/path_drawing.dart';

import '../../core/tokens.dart';
import '../../core/widgets.dart';
import '../../data/body_paths.dart';
import '../../data/muscle_map.dart';

/// Front and back body figures with the muscles an exercise works colored in.
class MuscleDiagram extends StatelessWidget {
  const MuscleDiagram({super.key, required this.highlight});

  final MuscleHighlight highlight;

  @override
  Widget build(BuildContext context) {
    final h = highlight;
    final text = Theme.of(context).textTheme;
    final summary = h.wholeBody
        ? 'Works the whole body.'
        : 'Main: ${h.mainNames.join(', ')}.'
            '${h.helperNames.isEmpty ? '' : ' Helps: ${h.helperNames.join(', ')}.'}';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          label: 'Body diagram. $summary',
          excludeSemantics: true,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (final back in const [false, true]) ...[
                if (back) const SizedBox(width: 24),
                Column(
                  children: [
                    SizedBox(
                      width: 118,
                      height: 208,
                      child: CustomPaint(painter: _FigurePainter(h, back)),
                    ),
                    const SizedBox(height: 4),
                    Text(back ? 'Back' : 'Front',
                        style: const TextStyle(
                            fontSize: 12, color: AppColors.gray400)),
                  ],
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            Pill(h.wholeBody ? 'Whole body' : 'Main muscle',
                color: AppColors.coral),
            if (h.secondary.isNotEmpty)
              const Pill('Helping muscle', color: AppColors.amber),
          ],
        ),
        const SizedBox(height: 8),
        Text(summary,
            style: text.bodySmall?.copyWith(color: AppColors.gray300)),
      ],
    );
  }
}

class _FigurePainter extends CustomPainter {
  _FigurePainter(this.h, this.back);

  final MuscleHighlight h;
  final bool back;

  static final Map<String, List<Path>> _cache = {};

  static List<Path> _paths(String key, List<String> svg) => _cache.putIfAbsent(
        key,
        () => [for (final d in svg) parseSvgPathData(d)],
      );

  @override
  void paint(Canvas canvas, Size size) {
    final view = back ? kMaleBack : kMaleFront;
    canvas.scale(size.width / view.w, size.height / view.h);
    canvas.translate(-view.x, -view.y);
    final line = Paint()
      ..color = AppColors.gray400.withValues(alpha: 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final plain = Paint()..color = AppColors.container;
    final main = Paint()..color = AppColors.coral.withValues(alpha: 0.9);
    final help = Paint()..color = AppColors.amber.withValues(alpha: 0.75);
    final id = back ? 'b' : 'f';
    // Plain parts first, then helpers, then the main muscles on top.
    for (final pass in const [0, 1, 2]) {
      for (final entry in view.parts.entries) {
        final isMain = h.primary.contains(entry.key);
        final isHelp = !isMain && h.secondary.contains(entry.key);
        final level = isMain ? 2 : (isHelp ? 1 : 0);
        if (level != pass) continue;
        final fill = isMain ? main : (isHelp ? help : plain);
        for (final p in _paths('$id:${entry.key}', entry.value)) {
          canvas.drawPath(p, fill);
          canvas.drawPath(p, line);
        }
      }
    }
  }

  @override
  bool shouldRepaint(_FigurePainter old) =>
      old.back != back || old.h != h;
}
