import 'dart:typed_data';

import 'package:flutter/material.dart' hide Text;
import 'package:crossgym/core/i18n.dart';

import '../../core/tokens.dart';
import '../../core/widgets.dart';
import '../../data/app_state.dart';
import '../../data/export/speech.dart';
import '../../data/food_parser.dart';
import '../../data/nutrition.dart';
import 'food_image.dart';

/// Add foods by speaking (or typing) a sentence such as
/// "two boiled eggs and a plate of rice for lunch".
/// [initialText] pre-fills the sentence (used by the assistant).
Future<void> showVoiceFoodSheet(BuildContext context, DateTime day,
        {String initialText = '', bool autoListen = true}) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.sheet,
      builder: (_) => VoiceFoodSheet(
          day: day, initialText: initialText, autoListen: autoListen),
    );

class VoiceFoodSheet extends StatefulWidget {
  const VoiceFoodSheet({
    super.key,
    required this.day,
    this.initialText = '',
    this.autoListen = true,
    this.photo,
  });

  final DateTime day;
  final String initialText;
  final bool autoListen;

  /// A meal photo to show while the person describes or picks the food.
  final Uint8List? photo;

  @override
  State<VoiceFoodSheet> createState() => _VoiceFoodSheetState();
}

class _VoiceFoodSheetState extends State<VoiceFoodSheet> {
  final _speech = SpeechListener();
  late final _text = TextEditingController(text: widget.initialText);
  bool _listening = false;
  String? _message;
  Meal? _meal;
  final Set<int> _removed = {};
  final Map<int, FoodItem> _swapped = {};

  @override
  void initState() {
    super.initState();
    if (widget.autoListen && _speech.supported && widget.initialText.isEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _listen();
      });
    }
  }

  @override
  void dispose() {
    _speech.stop();
    _text.dispose();
    super.dispose();
  }

  void _listen() {
    setState(() {
      _listening = true;
      _message = null;
    });
    _speech.start(
      onText: (t, _) {
        if (!mounted) return;
        setState(() {
          _text.text = t;
          _removed.clear();
          _swapped.clear();
        });
      },
      onDone: () {
        if (mounted) setState(() => _listening = false);
      },
      onError: (why) {
        if (mounted) {
          setState(() {
            _listening = false;
            _message = why;
          });
        }
      },
    );
  }

  DateTime get _when {
    final now = DateTime.now();
    final d = widget.day;
    if (DateUtils.isSameDay(d, now)) return now;
    return DateTime(d.year, d.month, d.day, 12);
  }

  void _add(ParsedMeal parsed, List<(int, ParsedFood)> items) {
    final state = AppScope.of(context);
    final meal = _meal ?? parsed.meal ?? Meal.forTime(_when);
    for (final (i, p) in items) {
      final food = _swapped[i] ?? p.food;
      final m = p.portion.macros(food);
      state.addFood(
        name: '${food.name} (${p.portion.label(food)})',
        kcal: m.kcal,
        protein: m.protein,
        carbs: m.carbs,
        fat: m.fat,
        meal: meal,
        emoji: food.emoji,
        food: food.name,
        at: _when,
      );
    }
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(
            '${items.length} food${items.length == 1 ? '' : 's'} added to ${meal.label.toLowerCase()}')));
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final inset = MediaQuery.viewInsetsOf(context).bottom;
    final parsed = parseMeal(_text.text);
    final items = [
      for (var i = 0; i < parsed.foods.length; i++)
        if (!_removed.contains(i)) (i, parsed.foods[i]),
    ];
    final meal = _meal ?? parsed.meal ?? Meal.forTime(_when);
    var total = 0;
    for (final (i, p) in items) {
      total += p.portion.macros(_swapped[i] ?? p.food).kcal;
    }
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + inset),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Expanded(child: Text(widget.photo != null ? 'Add from photo' : 'Add by voice',
                      style: text.titleLarge)),
              IconButton(
                tooltip: tr(context, 'Close'),
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close),
              ),
            ]),
            if (widget.photo != null) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Image.memory(widget.photo!,
                    height: 140, width: double.infinity, fit: BoxFit.cover),
              ),
              const SizedBox(height: 8),
            ],
            if (widget.photo != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(
                  'The app cannot recognise food in a photo yet (that needs '
                  'an AI service that is not connected). Tell it what is on '
                  'the plate and it fills in the calories.',
                  style: text.bodySmall?.copyWith(color: AppColors.amber),
                ),
              ),
            Text(
              'Say what you ate, for example "two boiled eggs and a plate of '
              'rice for lunch", or type it.',
              style: text.bodySmall?.copyWith(color: AppColors.gray400),
            ),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(
                child: TextField(
                  controller: _text,
                  minLines: 1,
                  maxLines: 3,
                  onChanged: (_) => setState(() {
                    _removed.clear();
                    _swapped.clear();
                  }),
                  decoration: InputDecoration(
                    hintText: tr(context, _listening ? 'Listening...' : 'What did you eat?'),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                tooltip: tr(context, _listening ? 'Stop listening' : 'Speak'),
                onPressed: !_speech.supported
                    ? null
                    : () {
                        if (_listening) {
                          _speech.stop();
                          setState(() => _listening = false);
                        } else {
                          _listen();
                        }
                      },
                icon: Icon(_listening ? Icons.stop : Icons.mic),
              ),
            ]),
            if (!_speech.supported)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  'This browser has no voice input (try Chrome or Edge). You '
                  'can still type.',
                  style: text.bodySmall?.copyWith(color: AppColors.amber),
                ),
              ),
            if (_message != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(_message!,
                    style: text.bodySmall?.copyWith(color: AppColors.amber)),
              ),
            const SizedBox(height: 12),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(children: [
                for (final m in Meal.values)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(m.label),
                      selected: meal == m,
                      onSelected: (_) => setState(() => _meal = m),
                    ),
                  ),
              ]),
            ),
            const SizedBox(height: 12),
            for (final (i, p) in items) ...[
              _FoodRow(
                parsed: p,
                food: _swapped[i] ?? p.food,
                onSwap: (f) => setState(() => _swapped[i] = f),
                onRemove: () => setState(() => _removed.add(i)),
              ),
              const SizedBox(height: 8),
            ],
            if (_text.text.trim().isNotEmpty && items.isEmpty)
              Text(
                'No food recognised yet. Try simpler words like "rice" or '
                '"chicken breast", or use Quick add.',
                style: text.bodySmall?.copyWith(color: AppColors.gray400),
              ),
            if (parsed.unknown.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  'Not found: ${parsed.unknown.join(', ')}. Add these with '
                  'Quick add or Custom.',
                  style: text.bodySmall?.copyWith(color: AppColors.amber),
                ),
              ),
            if (items.isNotEmpty)
              Text(
                'Matched by words, so check each food and amount. Values are '
                'approximate.',
                style: text.bodySmall?.copyWith(color: AppColors.gray400),
              ),
            const SizedBox(height: 12),
            FilledButton(
              style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(50)),
              onPressed: items.isEmpty ? null : () => _add(parsed, items),
              child: Text(items.isEmpty
                  ? 'Add foods'
                  : 'Add ${items.length} food${items.length == 1 ? '' : 's'}  ($total cal)'),
            ),
          ],
        ),
      ),
    );
  }
}

class _FoodRow extends StatelessWidget {
  const _FoodRow({
    required this.parsed,
    required this.food,
    required this.onSwap,
    required this.onRemove,
  });

  final ParsedFood parsed;
  final FoodItem food;
  final ValueChanged<FoodItem> onSwap;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final m = parsed.portion.macros(food);
    final options = [parsed.food, ...parsed.alternatives];
    return NeoCard(
      radius: 16,
      padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
      child: Row(children: [
        FoodImage(foodName: food.name, emoji: food.emoji, size: 40),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (options.length > 1)
                DropdownButtonHideUnderline(
                  child: DropdownButton<FoodItem>(
                    isDense: true,
                    isExpanded: true,
                    value: options.contains(food) ? food : options.first,
                    items: [
                      for (final o in options)
                        DropdownMenuItem(
                            value: o,
                            child: Text(o.name,
                                maxLines: 1, overflow: TextOverflow.ellipsis)),
                    ],
                    onChanged: (v) {
                      if (v != null) onSwap(v);
                    },
                  ),
                )
              else
                Text(food.name, maxLines: 2),
              Text(
                '${parsed.portion.label(food)}  -  P ${m.protein.round()} '
                'C ${m.carbs.round()} F ${m.fat.round()} g',
                style: mono(
                    size: 11,
                    weight: FontWeight.w500,
                    color: AppColors.gray400),
              ),
            ],
          ),
        ),
        Text('${m.kcal}', style: mono(size: 15)),
        IconButton(
          tooltip: tr(context, 'Remove ${food.name}'),
          onPressed: onRemove,
          icon: const Icon(Icons.close, size: 18, color: AppColors.gray400),
        ),
      ]),
    );
  }
}
