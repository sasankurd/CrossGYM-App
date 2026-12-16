import 'package:flutter/material.dart' hide Text;
import 'package:crossgym/core/i18n.dart';

import '../../core/shell_nav.dart';
import '../../core/tokens.dart';
import '../../core/widgets.dart';
import '../../data/analysis.dart';
import '../../data/app_state.dart';
import '../../data/assistant.dart';
import '../../data/export/speech.dart';
import '../analysis/analysis_screen.dart';
import '../nutrition/voice_food_sheet.dart';

AssistantFacts _facts(AppState s) {
  final now = DateTime.now();
  final profile = s.profile;
  final program = s.activeProgram;
  final months = recentMonths(s.records, now);
  final a = months[months.length - 2];
  final b = months.last;
  final hasSets = months.any((m) => !m.isEmpty);
  final day = program.days.isEmpty ? null : program.upNext;
  return AssistantFacts(
    targetKcal: profile?.targetKcal,
    eatenKcal: s.caloriesOn(now),
    proteinTarget: profile?.proteinG,
    proteinEaten: s.proteinOn(now),
    nextDayName: day?.name,
    nextDayType: day?.effectiveType.label,
    nextDayExercises: day?.items.length ?? 0,
    streakDays: s.streakDays,
    readiness: s.readiness,
    suggestedType: s.leastTrainedType.label,
    lastWeekSessions: s.lastWeekLogs.length,
    insights: hasSets
        ? insights(a, b, liftChanges(s.records, a.month, b.month))
        : const [],
  );
}

class _Msg {
  const _Msg(this.mine, this.text, [this.reply]);
  final bool mine;
  final String text;
  final AssistantReply? reply;
}

/// Chat with the rule-based assistant (Hub).
class AssistantScreen extends StatefulWidget {
  const AssistantScreen({super.key});

  @override
  State<AssistantScreen> createState() => _AssistantScreenState();
}

class _AssistantScreenState extends State<AssistantScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final _speech = SpeechListener();
  final List<_Msg> _msgs = [];
  bool _listening = false;

  @override
  void dispose() {
    _speech.stop();
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _ask(String q) {
    final question = q.trim();
    if (question.isEmpty) return;
    final r = answer(question, _facts(AppScope.of(context)));
    setState(() {
      _msgs
        ..add(_Msg(true, question))
        ..add(_Msg(false, r.text, r));
      _input.clear();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(_scroll.position.maxScrollExtent,
            duration: const Duration(milliseconds: 200), curve: Curves.easeOut);
      }
    });
  }

  void _mic() {
    if (_listening) {
      _speech.stop();
      setState(() => _listening = false);
      return;
    }
    setState(() => _listening = true);
    _speech.start(
      onText: (t, isFinal) {
        if (!mounted) return;
        setState(() => _input.text = t);
      },
      onDone: () {
        if (!mounted) return;
        final t = _input.text;
        setState(() => _listening = false);
        if (t.trim().isNotEmpty) _ask(t);
      },
      onError: (why) {
        if (!mounted) return;
        setState(() => _listening = false);
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(why)));
      },
    );
  }

  void _run(AssistantReply r) {
    switch (r.action) {
      case AssistantAction.logFood:
        showVoiceFoodSheet(context, DateTime.now(),
            initialText: r.payload ?? '', autoListen: false);
      case AssistantAction.openAnalysis:
        Navigator.of(context).push(MaterialPageRoute<void>(
            builder: (_) => const AnalysisScreen()));
      case AssistantAction.openTrain:
        Navigator.of(context).pop();
        ShellNav.maybeOf(context)?.go(ShellNav.train);
      case AssistantAction.openFuel:
        Navigator.of(context).pop();
        ShellNav.maybeOf(context)?.go(ShellNav.fuel);
      case AssistantAction.none:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Assistant')),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              controller: _scroll,
              padding: const EdgeInsets.all(16),
              children: [
                NeoCard(
                  child: Text(
                    'Ask about your calories, training, progress or '
                    'recovery, or tell me what you ate. I answer from your '
                    'own data using fixed rules. I am not a live AI model, '
                    'so I only understand the topics below.',
                    style: text.bodySmall
                        ?.copyWith(color: AppColors.gray300, height: 1.4),
                  ),
                ),
                const SizedBox(height: 12),
                if (_msgs.isEmpty)
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final e in assistantExamples)
                        ActionChip(label: Text(e), onPressed: () => _ask(e)),
                    ],
                  ),
                for (final m in _msgs) ...[
                  Align(
                    alignment:
                        m.mine ? Alignment.centerRight : Alignment.centerLeft,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                          maxWidth: MediaQuery.sizeOf(context).width * 0.82),
                      child: Container(
                        margin: const EdgeInsets.only(top: 10),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: m.mine
                              ? AppColors.volt.withValues(alpha: 0.16)
                              : AppColors.container,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(m.text, style: text.bodyMedium?.copyWith(height: 1.4)),
                            if (m.reply != null &&
                                m.reply!.action != AssistantAction.none) ...[
                              const SizedBox(height: 8),
                              OutlinedButton(
                                onPressed: () => _run(m.reply!),
                                child: Text(m.reply!.actionLabel ?? 'Open'),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
              child: Row(children: [
                Expanded(
                  child: TextField(
                    controller: _input,
                    textInputAction: TextInputAction.send,
                    onSubmitted: _ask,
                    decoration: InputDecoration(
                      hintText: tr(context, _listening ? 'Listening...' : 'Ask me something'),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                if (_speech.supported)
                  IconButton.outlined(
                    tooltip: tr(context, _listening ? 'Stop listening' : 'Speak'),
                    onPressed: _mic,
                    icon: Icon(_listening ? Icons.stop : Icons.mic_none),
                  ),
                IconButton.filled(
                  tooltip: tr(context, 'Send'),
                  onPressed: () => _ask(_input.text),
                  icon: const Icon(Icons.send, size: 18),
                ),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}
