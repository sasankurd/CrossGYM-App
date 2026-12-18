import 'package:flutter/material.dart' hide Text;
import 'package:crossgym/core/i18n.dart';

import '../../core/exercise_art.dart';
import '../../core/tokens.dart';
import '../../core/widgets.dart';
import '../../data/exercise_info.dart';
import '../../data/models.dart';
import '../../data/muscle_map.dart';
import 'motion_figure.dart';
import 'muscle_diagram.dart';

/// Shows how to do an exercise: pictures, muscles, equipment and the steps.
Future<void> showExerciseInfo(BuildContext context, Exercise e,
    {VoidCallback? onAdd}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.sheet,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) => SizedBox(
      height: MediaQuery.sizeOf(sheetContext).height * 0.85,
      child: _ExerciseInfoBody(
        exercise: e,
        onAdd: onAdd == null
            ? null
            : () {
                Navigator.of(sheetContext).pop();
                onAdd();
              },
      ),
    ),
  );
}

class _ExerciseInfoBody extends StatelessWidget {
  const _ExerciseInfoBody({required this.exercise, this.onAdd});

  final Exercise exercise;
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final e = exercise;
    return SafeArea(
      child: FutureBuilder<ExerciseInfo?>(
        future: loadExerciseInfo(e.slug),
        builder: (context, snap) {
          final info = snap.data;
          final chips = <String>[
            if (e.muscle != null) e.muscle!,
            if (e.equipment != null) e.equipment!,
            if (info != null && info.level.isNotEmpty)
              info.level[0].toUpperCase() + info.level.substring(1),
            e.sub,
          ];
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(e.name,
                        style: text.titleLarge, maxLines: 3),
                  ),
                  IconButton(
                    tooltip: tr(context, 'Close'),
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (e.photo != null)
                Row(
                  children: [
                    for (var i = 0; i < 2; i++) ...[
                      if (i == 1) const SizedBox(width: 10),
                      Expanded(
                        child: AspectRatio(
                          aspectRatio: 1,
                          child: LayoutBuilder(
                            builder: (context, c) => _Photo(e, i, c.maxWidth),
                          ),
                        ),
                      ),
                    ],
                  ],
                )
              else
                Center(child: ExerciseArt(slug: e.slug, size: 180, animate: true)),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [for (final c in chips) Pill(c)],
              ),
              if (info != null && info.secondary.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text('Also works: ${info.secondary.join(', ')}',
                    style: text.bodySmall?.copyWith(color: AppColors.gray300)),
              ],
              const SizedBox(height: 18),
              const SectionLabel('Muscles worked'),
              const SizedBox(height: 10),
              MotionFigure(
                exercise: e,
                highlight: highlightFor(e, helpers: info?.secondary ?? const []),
              ),
              const SizedBox(height: 14),
              MuscleDiagram(
                highlight: highlightFor(e, helpers: info?.secondary ?? const []),
              ),
              const SizedBox(height: 18),
              const SectionLabel('How to do it'),
              const SizedBox(height: 8),
              if (snap.connectionState != ConnectionState.done)
                const Center(child: CircularProgressIndicator())
              else if (info == null || info.steps.isEmpty)
                Text('No written steps for this exercise yet.',
                    style: text.bodyMedium?.copyWith(color: AppColors.gray300))
              else
                for (var i = 0; i < info.steps.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: 26,
                          child: Text('${i + 1}.',
                              style: mono(
                                  size: 13, color: AppColors.gray400)),
                        ),
                        Expanded(
                          child: Text(info.steps[i],
                              style: text.bodyMedium?.copyWith(height: 1.4)),
                        ),
                      ],
                    ),
                  ),
              if (onAdd != null) ...[
                const SizedBox(height: 8),
                FilledButton.icon(
                  onPressed: onAdd,
                  icon: const Icon(Icons.add),
                  label: const Text('Add to day'),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _Photo extends StatelessWidget {
  const _Photo(this.e, this.i, this.width);

  final Exercise e;
  final int i;
  final double width;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: ColoredBox(
        color: const Color(0xFFFFFFFF),
        child: Image.network(
          e.photoUrl(i)!,
          fit: BoxFit.cover,
          cacheWidth: (width * 2).round(),
          semanticLabel: e.name,
          errorBuilder: (_, __, ___) => const Icon(Icons.fitness_center,
              color: Color(0xFF8A95A5)),
        ),
      ),
    );
  }
}
