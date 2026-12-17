import 'package:flutter/material.dart' hide Text;
import 'package:crossgym/core/i18n.dart';

import '../../core/tokens.dart';
import '../../core/widgets.dart';

/// Opens the health and safety notice.
void openSafetyNotice(BuildContext context) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (_) => const SafetyScreen()),
  );
}

/// What the app can and cannot do for your health, in plain words.
class SafetyScreen extends StatelessWidget {
  const SafetyScreen({super.key});

  static const _sections = <(String, List<String>)>[
    (
      'Before you start',
      [
        'See a doctor before you start if you have a health condition or an '
            'injury, heart or blood pressure problems, are pregnant, or have '
            'not exercised for a long time.',
        'Warm up first and begin lighter than you think you need. Add weight '
            'and time slowly.',
      ]
    ),
    (
      'While you train',
      [
        'Stop at once if you feel chest pain, dizziness, severe shortness of '
            'breath, or sharp or sudden pain. Get medical help. In an '
            'emergency, call your local emergency number.',
        'Hard formats such as AMRAP, EMOM, Tabata and WODs are very '
            'demanding. Scale them down if you are new, drink water and rest '
            'when you need to.',
        'Use a spotter or safe equipment for heavy lifts, and train in a '
            'safe space.',
      ]
    ),
    (
      'Food and calories',
      [
        'Calorie and protein targets are estimates from a standard formula. '
            'Real needs vary from person to person.',
        'Do not use these numbers to eat very little. If you have or have '
            'had an eating disorder, or worries about food, talk to a doctor '
            'or dietitian first.',
        'Weight loss targets are not offered under 18.',
      ]
    ),
    (
      'Estimates and tools',
      [
        'Readiness, the recovery map, heart-rate zones and pain swaps are '
            'rough estimates from what you log. They are not medical '
            'measurements and cannot diagnose anything.',
        'The assistant and the analysis follow fixed rules. They are not a '
            'live AI model and can be wrong.',
        'You train at your own risk. CrossGYM and the people who make it are '
            'not responsible for injury or harm.',
      ]
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Health and safety')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const NeoCard(
                accent: true,
                child: Text(
                  'CrossGYM gives general fitness and nutrition information. '
                  'It is not medical advice and does not replace a doctor, '
                  'physiotherapist or dietitian.',
                  style: TextStyle(fontSize: 15, height: 1.4),
                ),
              ),
              for (final (title, items) in _sections) ...[
                const SizedBox(height: 20),
                SectionLabel(title),
                const SizedBox(height: 8),
                for (final line in items)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Padding(
                          padding: EdgeInsetsDirectional.only(top: 7),
                          child: Icon(Icons.circle,
                              size: 6, color: AppColors.gray400),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(line,
                              style: text.bodyMedium?.copyWith(height: 1.45)),
                        ),
                      ],
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
