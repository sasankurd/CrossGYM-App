import 'package:flutter/material.dart' hide Text;
import 'package:crossgym/core/i18n.dart';

import '../../core/exercise_art.dart';
import '../../core/tokens.dart';
import '../../core/widgets.dart';
import '../../data/app_state.dart';
import '../../data/injury.dart';

/// Flag a sore spot and swap the planned exercises that load it.
Future<void> showPainSheet(BuildContext context, int dayIndex) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.sheet,
      builder: (_) => PainSheet(dayIndex: dayIndex),
    );

class PainSheet extends StatefulWidget {
  const PainSheet({super.key, required this.dayIndex});

  final int dayIndex;

  @override
  State<PainSheet> createState() => _PainSheetState();
}

class _PainSheetState extends State<PainSheet> {
  BodyArea? _area;
  PainSide _side = PainSide.both;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final text = Theme.of(context).textTheme;
    final flags = state.painFlags;
    final items = state.planFor(widget.dayIndex);
    final swaps = suggestSwaps(items, state.painAreas);
    final swappable = swaps.where((s) => s.to != null).toList();
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
          16, 16, 16, 16 + MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Expanded(
                child: Text('Pain and soreness', style: text.titleLarge)),
            IconButton(
              tooltip: tr(context, 'Close'),
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.close),
            ),
          ]),
          Text(
            'Flag what hurts before you train. The app finds exercises in '
            'this day that load that joint and suggests another one for the '
            'same muscle.',
            style: text.bodySmall?.copyWith(color: AppColors.gray400),
          ),
          const SizedBox(height: 14),
          const SectionLabel('Where does it hurt?'),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final a in BodyArea.values)
              ChoiceChip(
                label: Text(a.label),
                selected: _area == a,
                onSelected: (_) => setState(() => _area = a),
              ),
          ]),
          if (_area != null) ...[
            const SizedBox(height: 12),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final s in PainSide.values)
                ChoiceChip(
                  label: Text(s.label),
                  selected: _side == s,
                  onSelected: (_) => setState(() => _side = s),
                ),
            ]),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: () {
                state.setPain(PainFlag(_area!, _side));
                setState(() => _area = null);
              },
              icon: const Icon(Icons.flag_outlined),
              label: Text('Flag ${PainFlag(_area!, _side).label.toLowerCase()}'),
            ),
          ],
          if (flags.isNotEmpty) ...[
            const SizedBox(height: 16),
            const SectionLabel('Flagged'),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final f in flags)
                InputChip(
                  label: Text(f.label),
                  avatar: const Icon(Icons.healing, size: 16),
                  onDeleted: () => state.clearPain(f.area),
                  deleteButtonTooltipMessage: 'Clear ${f.label}',
                ),
            ]),
            const SizedBox(height: 16),
            const SectionLabel('Suggested swaps for this day'),
            const SizedBox(height: 8),
            if (items.isEmpty)
              Text('Nothing planned in this day yet.',
                  style: text.bodySmall?.copyWith(color: AppColors.gray400))
            else if (swaps.isEmpty)
              Text(
                'None of the exercises in this day load a flagged area.',
                style: text.bodyMedium,
              )
            else
              for (final s in swaps) ...[
                _SwapRow(swap: s),
                const SizedBox(height: 8),
              ],
            if (swappable.isNotEmpty) ...[
              const SizedBox(height: 8),
              FilledButton(
                style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(50)),
                onPressed: () {
                  final messenger = ScaffoldMessenger.of(context);
                  final undo = state.applySwaps(widget.dayIndex, swaps);
                  Navigator.of(context).pop();
                  messenger.showSnackBar(SnackBar(
                    content: Text(
                        '${undo.length} exercise${undo.length == 1 ? '' : 's'} swapped'),
                    action: SnackBarAction(
                      label: 'Undo',
                      onPressed: () => state.undoSwaps(widget.dayIndex, undo),
                    ),
                  ));
                },
                child: Text(
                    'Swap ${swappable.length} exercise${swappable.length == 1 ? '' : 's'}'),
              ),
              const SizedBox(height: 4),
              Text(
                'Reps are kept. Weights reset to 0 because each exercise '
                'needs its own load: start light.',
                style: text.bodySmall?.copyWith(color: AppColors.gray400),
              ),
            ],
          ],
          const SizedBox(height: 16),
          NeoCard(
            radius: 16,
            child: Text(
              'This is general guidance, not medical advice. Stop if pain '
              'gets sharper while you train. See a doctor or physiotherapist '
              'for sharp or sudden pain, swelling, numbness, pain after a '
              'fall, or pain that does not settle.',
              style: text.bodySmall
                  ?.copyWith(color: AppColors.amber, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}

class _SwapRow extends StatelessWidget {
  const _SwapRow({required this.swap});

  final Swap swap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final to = swap.to;
    return NeoCard(
      radius: 16,
      padding: const EdgeInsets.all(12),
      child: Row(children: [
        if (to != null) ExerciseArt(slug: to.slug, size: 52),
        if (to != null) const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                to == null ? swap.fromName : '${swap.fromName}  to  ${to.name}',
                style: text.titleSmall,
              ),
              const SizedBox(height: 2),
              Text(
                to == null
                    ? 'Loads your ${swap.because.map((a) => a.label.toLowerCase()).join(' and ')}. '
                        'Nothing in the app trains ${swap.muscle.label.toLowerCase()} without it. '
                        'Skip it today or ask a physio.'
                    : 'Same muscle (${swap.muscle.label.toLowerCase()}), less load on your '
                        '${swap.because.map((a) => a.label.toLowerCase()).join(' and ')}.'
                        '${swap.note == null ? '' : ' ${swap.note}'}',
                style: text.bodySmall
                    ?.copyWith(color: AppColors.gray300, height: 1.35),
              ),
            ],
          ),
        ),
      ]),
    );
  }
}
