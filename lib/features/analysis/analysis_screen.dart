import 'package:flutter/material.dart' hide Text;
import 'package:crossgym/core/i18n.dart';

import '../../core/tokens.dart';
import '../../core/widgets.dart';
import '../../data/analysis.dart';
import '../../data/app_state.dart';

enum _Measure { volume, weight }

/// Hub section: progressive overload summary with a link to the full view.
class ProgressAnalysisCard extends StatelessWidget {
  const ProgressAnalysisCard({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final now = DateTime.now();
    final logs = state.records;
    final months = recentMonths(logs, now);
    final cur = months.last;
    final prev = months[months.length - 2];
    final has = months.any((m) => !m.isEmpty);
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionLabel('Progress analysis'),
        const SizedBox(height: 10),
        NeoCard(
          onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) => const AnalysisScreen())),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Expanded(
                  child: Text('Progressive overload',
                      style: text.titleMedium),
                ),
                const Icon(Icons.chevron_right, color: AppColors.gray400),
              ]),
              const SizedBox(height: 4),
              if (!has)
                Text(
                  'Finish workouts with Start workout and tick your sets. '
                  'Your weight and volume will be compared month by month '
                  'here.',
                  style: text.bodySmall
                      ?.copyWith(color: AppColors.gray300, height: 1.4),
                )
              else ...[
                Text(
                  '${monthLabel(cur.month)} against ${monthLabel(prev.month)}',
                  style: text.bodySmall?.copyWith(color: AppColors.gray400),
                ),
                const SizedBox(height: 12),
                Row(children: [
                  _Delta('Volume', prev.volume, cur.volume, prev.isEmpty),
                  const SizedBox(width: 10),
                  _Delta('Heaviest', prev.heaviestKg, cur.heaviestKg,
                      prev.isEmpty,
                      unit: 'kg'),
                  const SizedBox(width: 10),
                  _Delta('Est. 1RM', prev.bestOneRepMax, cur.bestOneRepMax,
                      prev.isEmpty,
                      unit: 'kg'),
                ]),
                const SizedBox(height: 12),
                _Bars(months: months, measure: _Measure.volume, height: 56),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _Delta extends StatelessWidget {
  const _Delta(this.label, this.before, this.after, this.noBefore,
      {this.unit = 'kg'});

  final String label;
  final double before;
  final double after;
  final bool noBefore;
  final String unit;

  @override
  Widget build(BuildContext context) {
    final pct = pctChange(before, after);
    final color = noBefore || pct.abs() < 0.5
        ? AppColors.gray300
        : pct > 0
            ? AppColors.emerald
            : AppColors.coral;
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: const TextStyle(color: AppColors.gray400, fontSize: 12)),
          const SizedBox(height: 2),
          Text(
            noBefore ? '--' : '${pct >= 0 ? '+' : ''}${pct.toStringAsFixed(0)}%',
            style: mono(size: 20, weight: FontWeight.w700, color: color),
          ),
          Text(
            '${after >= 10000 ? '${(after / 1000).toStringAsFixed(1)}k' : after.round()} $unit',
            style: const TextStyle(color: AppColors.gray400, fontSize: 11),
          ),
        ],
      ),
    );
  }
}

class _Bars extends StatelessWidget {
  const _Bars({
    required this.months,
    required this.measure,
    this.height = 120,
    this.selected = const {},
  });

  final List<MonthStats> months;
  final _Measure measure;
  final double height;
  final Set<DateTime> selected;

  double _value(MonthStats m) =>
      measure == _Measure.volume ? m.volume : m.heaviestKg;

  @override
  Widget build(BuildContext context) {
    final max = months.map(_value).fold(0.0, (a, b) => b > a ? b : a);
    return SizedBox(
      height: height + 24,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final m in months)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Container(
                      height: max == 0
                          ? 3
                          : (_value(m) / max * height).clamp(3.0, height),
                      decoration: BoxDecoration(
                        color: selected.contains(m.month)
                            ? AppColors.volt
                            : AppColors.volt.withValues(alpha: 0.35),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    const SizedBox(height: 4),
                    SizedBox(
                      height: 16,
                      child: Text(m.shortLabel,
                          maxLines: 1,
                          style: const TextStyle(
                              color: AppColors.gray400, fontSize: 10)),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Full month-by-month overload analysis.
class AnalysisScreen extends StatefulWidget {
  const AnalysisScreen({super.key});

  @override
  State<AnalysisScreen> createState() => _AnalysisScreenState();
}

class _AnalysisScreenState extends State<AnalysisScreen> {
  _Measure _measure = _Measure.volume;
  bool _sample = false;
  bool _yearly = false;
  int? _before;
  int? _after;

  void _setMode(int i) => setState(() {
        _yearly = i == 1;
        _before = null;
        _after = null;
      });

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final now = DateTime.now();
    final real = state.records;
    final logs = _sample ? [...sampleHistory(now)] : real;
    final months = _yearly
        ? recentYears(logs, now)
        : recentMonths(logs, now, count: 24);
    final after = _after ?? months.length - 1;
    final before = _before ?? months.length - 2;
    final a = months[before];
    final b = months[after];
    final lifts = liftChanges(logs, a.month, b.month, year: _yearly);
    final notes = insights(a, b, lifts);
    final empty = months.every((m) => m.isEmpty);
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Progress analysis')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (_sample)
            NeoCard(
              child: Row(children: [
                const Icon(Icons.science_outlined, color: AppColors.amber),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Sample data. These numbers are made up to show how the '
                    'analysis looks. They are not yours.',
                    style: text.bodySmall?.copyWith(color: AppColors.amber),
                  ),
                ),
              ]),
            ),
          if (_sample) const SizedBox(height: 12),
          SubTabs(
            labels: const ['Volume', 'Heaviest weight'],
            index: _measure.index,
            onChanged: (i) => setState(() => _measure = _Measure.values[i]),
          ),
          const SizedBox(height: 6),
          Text(
            _measure == _Measure.volume
                ? 'Volume is reps x kg added up for every set you did.'
                : 'Heaviest single set you completed each month.',
            style: text.bodySmall?.copyWith(color: AppColors.gray400),
          ),
          const SizedBox(height: 12),
          NeoCard(
            child: _Bars(
              months: months.length > 12
                  ? months.sublist(months.length - 12)
                  : months,
              measure: _measure,
              selected: {a.month, b.month},
            ),
          ),
          const SizedBox(height: 16),
          SubTabs(
            labels: const ['Months', 'Years'],
            index: _yearly ? 1 : 0,
            onChanged: _setMode,
          ),
          const SizedBox(height: 12),
          SectionLabel(_yearly ? 'Compare years' : 'Compare months'),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(
              child: _MonthPicker(
                  label: 'From',
                  months: months,
                  index: before,
                  onChanged: (i) => setState(() => _before = i)),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _MonthPicker(
                  label: 'To',
                  months: months,
                  index: after,
                  onChanged: (i) => setState(() => _after = i)),
            ),
          ]),
          const SizedBox(height: 12),
          _CompareTable(a: a, b: b),
          const SizedBox(height: 16),
          const SectionLabel('Analysis'),
          const SizedBox(height: 8),
          NeoCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final n in notes)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Padding(
                          padding: EdgeInsets.only(top: 6, right: 10),
                          child: Icon(Icons.circle,
                              size: 6, color: AppColors.volt),
                        ),
                        Expanded(
                            child: Text(n,
                                style: text.bodyMedium?.copyWith(height: 1.4))),
                      ],
                    ),
                  ),
                Text(
                  'Worked out by fixed rules from your logged sets. It is '
                  'not a live AI model.',
                  style: text.bodySmall?.copyWith(color: AppColors.gray400),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const SectionLabel('By exercise'),
          const SizedBox(height: 8),
          if (lifts.isEmpty)
            Text('No exercises in these months.',
                style: text.bodySmall?.copyWith(color: AppColors.gray400))
          else
            for (final l in lifts) ...[
              _LiftRow(l: l),
              const SizedBox(height: 8),
            ],
          if (empty && !_sample) ...[
            const SizedBox(height: 8),
            Text(
              'Only workouts finished with Start workout record sets, so '
              'older logs do not appear here.',
              style: text.bodySmall?.copyWith(color: AppColors.gray400),
            ),
          ],
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () => setState(() => _sample = !_sample),
            icon: Icon(_sample ? Icons.close : Icons.science_outlined),
            label: Text(_sample ? 'Back to my data' : 'Preview with sample data'),
          ),
        ],
      ),
    );
  }
}

class _MonthPicker extends StatelessWidget {
  const _MonthPicker({
    required this.label,
    required this.months,
    required this.index,
    required this.onChanged,
  });

  final String label;
  final List<MonthStats> months;
  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return InputDecorator(
      decoration: InputDecoration(
          labelText: label, border: const OutlineInputBorder()),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<int>(
          isDense: true,
          isExpanded: true,
          value: index,
          items: [
            for (var i = 0; i < months.length; i++)
              DropdownMenuItem(
                  value: i, child: Text(months[i].label)),
          ],
          onChanged: (v) {
            if (v != null) onChanged(v);
          },
        ),
      ),
    );
  }
}

class _CompareTable extends StatelessWidget {
  const _CompareTable({required this.a, required this.b});

  final MonthStats a;
  final MonthStats b;

  @override
  Widget build(BuildContext context) {
    String n(double v) => v >= 10000
        ? '${(v / 1000).toStringAsFixed(1)}k'
        : (v == v.roundToDouble() ? v.round().toString() : v.toStringAsFixed(1));
    final rows = <(String, double, double)>[
      ('Sessions', a.sessions.toDouble(), b.sessions.toDouble()),
      ('Sets', a.sets.toDouble(), b.sets.toDouble()),
      ('Reps', a.reps.toDouble(), b.reps.toDouble()),
      ('Volume (kg)', a.volume, b.volume),
      ('Volume per session', a.volumePerSession, b.volumePerSession),
      ('Heaviest set (kg)', a.heaviestKg, b.heaviestKg),
      ('Avg kg per rep', a.avgKgPerRep, b.avgKgPerRep),
      ('Est. 1RM (kg)', a.bestOneRepMax, b.bestOneRepMax),
    ];
    const head = TextStyle(color: AppColors.gray400, fontSize: 12);
    return NeoCard(
      child: Column(children: [
        Row(children: [
          const Expanded(flex: 4, child: SizedBox()),
          Expanded(
              flex: 3,
              child: Text(a.shortLabel,
                  textAlign: TextAlign.right, style: head)),
          Expanded(
              flex: 3,
              child: Text(b.shortLabel,
                  textAlign: TextAlign.right, style: head)),
          const Expanded(
              flex: 3,
              child: Text('Change', textAlign: TextAlign.right, style: head)),
        ]),
        const Divider(height: 16),
        for (final r in rows)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Row(children: [
              Expanded(
                  flex: 4,
                  child: Text(r.$1, style: const TextStyle(fontSize: 13))),
              Expanded(
                  flex: 3,
                  child: Text(n(r.$2),
                      textAlign: TextAlign.right,
                      style: mono(size: 13, weight: FontWeight.w500))),
              Expanded(
                  flex: 3,
                  child: Text(n(r.$3),
                      textAlign: TextAlign.right,
                      style: mono(size: 13, weight: FontWeight.w500))),
              Expanded(
                  flex: 3, child: _Change(pctChange(r.$2, r.$3), r.$2 <= 0)),
            ]),
          ),
      ]),
    );
  }
}

class _Change extends StatelessWidget {
  const _Change(this.pct, this.none);

  final double pct;
  final bool none;

  @override
  Widget build(BuildContext context) {
    final color = none || pct.abs() < 0.5
        ? AppColors.gray400
        : pct > 0
            ? AppColors.emerald
            : AppColors.coral;
    return Text(
      none ? '--' : '${pct >= 0 ? '+' : ''}${pct.toStringAsFixed(0)}%',
      textAlign: TextAlign.right,
      style: mono(size: 13, weight: FontWeight.w700, color: color),
    );
  }
}

class _LiftRow extends StatelessWidget {
  const _LiftRow({required this.l});

  final LiftChange l;

  @override
  Widget build(BuildContext context) {
    final color = switch (l.verdict) {
      Overload.up => AppColors.emerald,
      Overload.down => AppColors.coral,
      Overload.flat => AppColors.amber,
      Overload.noData => AppColors.gray400,
    };
    String kg(double v) => v == 0 ? '--' : '${v.toStringAsFixed(1)} kg';
    return NeoCard(
      radius: 16,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Expanded(
                child: Text(l.name,
                    style: const TextStyle(fontWeight: FontWeight.w600))),
            Pill(l.verdict.label, color: color),
          ]),
          const SizedBox(height: 6),
          Text(
            'Top weight ${kg(l.beforeTopKg)} to ${kg(l.afterTopKg)}'
            '   Volume ${l.beforeVolume.round()} to ${l.afterVolume.round()} kg'
            '${l.inBoth ? '   Est. 1RM ${l.oneRepMaxPct >= 0 ? '+' : ''}${l.oneRepMaxPct.toStringAsFixed(0)}%' : ''}',
            style: const TextStyle(
                color: AppColors.gray300, fontSize: 12, height: 1.4),
          ),
        ],
      ),
    );
  }
}
