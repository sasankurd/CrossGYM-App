import 'package:flutter/material.dart' hide Text;
import 'package:crossgym/core/i18n.dart';

import '../data/app_state.dart';

/// Lets the person choose the app language. Each language is written in
/// itself so it can be found even when the current one is unreadable.
class LanguagePicker extends StatelessWidget {
  const LanguagePicker({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final l in AppLang.values)
          Semantics(
            button: true,
            selected: state.lang == l,
            child: ChoiceChip(
              label: Text(l.nativeName),
              selected: state.lang == l,
              showCheckmark: false,
              onSelected: (_) => state.setLang(l),
            ),
          ),
      ],
    );
  }
}
