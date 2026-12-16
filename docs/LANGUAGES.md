# Languages

English is the default. Also: Kurdish Sorani, Arabic, Persian, Turkish, Spanish, French, German, Russian.
Sorani, Arabic and Persian switch the whole app to right-to-left.

How it works
- `lib/core/i18n.dart` has a `Text` widget that replaces Flutter's. It looks the English string up in `lib/core/translations.dart` and shows the translation; unknown text stays English.
- Strings with values (for example "Step {0} of {1}") are matched as templates.
- The choice is saved on the device (`lang`) and asked on the sign-up screen and in Settings.

Adding or fixing a translation: add one row to `kTranslations` (order: ckb, ar, fa, tr, es, fr, de, ru). The test checks every row has 8 entries and the same placeholders.

Not translated yet: food and exercise names, demo people and posts, hint text inside input fields, long paragraphs (credits, watch help). All translations are machine-written and should be reviewed by native speakers, especially Sorani.
