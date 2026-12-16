import 'package:flutter/material.dart' as m;
import 'package:flutter/widgets.dart';

import 'translations.dart';

/// Languages the app can show. English is the default.
enum AppLang {
  en('en', 'English', false, 0),
  ckb('ckb', 'کوردی سۆرانی', true, 1),
  ar('ar', 'العربية', true, 2),
  fa('fa', 'فارسی', true, 3),
  tr('tr', 'Türkçe', false, 4),
  es('es', 'Español', false, 5),
  fr('fr', 'Français', false, 6),
  de('de', 'Deutsch', false, 7),
  ru('ru', 'Русский', false, 8);

  const AppLang(this.code, this.nativeName, this.rtl, this.column);

  /// Short language code, also what is saved on the device.
  final String code;

  /// The language written in itself, so people can find theirs.
  final String nativeName;

  /// Whether the language is written right to left.
  final bool rtl;

  /// Column in the translation table (0 means English, the source text).
  final int column;

  static AppLang fromCode(String? code) =>
      AppLang.values.firstWhere((l) => l.code == code, orElse: () => AppLang.en);

  /// The locale handed to Flutter's own widgets. Sorani has no built-in
  /// Flutter locale, so its dates and tooltips borrow Arabic.
  Locale get locale => Locale(this == AppLang.ckb ? 'ar' : code);
}

final RegExp _slot = RegExp(r'\{(\d+)\}');

class _Template {
  _Template(this.key, this.regex, this.order);
  final String key;
  final RegExp regex;
  final List<int> order;
}

List<_Template>? _templates;

List<_Template> _buildTemplates() {
  final list = <_Template>[];
  kTranslations.forEach((key, _) {
    if (!_slot.hasMatch(key)) return;
    final order = <int>[];
    final buf = StringBuffer('^');
    var last = 0;
    for (final mt in _slot.allMatches(key)) {
      buf.write(RegExp.escape(key.substring(last, mt.start)));
      buf.write('(.*?)');
      order.add(int.parse(mt.group(1)!));
      last = mt.end;
    }
    buf.write(RegExp.escape(key.substring(last)));
    buf.write(r'$');
    list.add(_Template(key, RegExp(buf.toString(), dotAll: true), order));
  });
  // Longer, more specific templates first.
  list.sort((a, b) => b.key.length.compareTo(a.key.length));
  return list;
}

final Map<String, String?> _cache = {};

/// Translates an English UI string. Unknown text stays as it is.
String trIn(AppLang lang, String text) {
  if (lang == AppLang.en || text.isEmpty) return text;
  final key = '${lang.code}|$text';
  if (_cache.containsKey(key)) return _cache[key] ?? text;
  String? result;
  final exact = kTranslations[text];
  if (exact != null) {
    result = exact[lang.column - 1];
  } else if (text.contains(RegExp(r'\d')) || text.contains(' ')) {
    _templates ??= _buildTemplates();
    for (final t in _templates!) {
      final mt = t.regex.firstMatch(text);
      if (mt == null) continue;
      final row = kTranslations[t.key]![lang.column - 1];
      final vals = <int, String>{};
      for (var i = 0; i < t.order.length; i++) {
        // Plain words inside a value ("Run", "Today") get translated too.
        final raw = mt.group(i + 1) ?? '';
        vals[t.order[i]] = trIn(lang, raw);
      }
      result = row.replaceAllMapped(_slot, (s) => vals[int.parse(s.group(1)!)] ?? '');
      break;
    }
  }
  if (_cache.length > 4000) _cache.clear();
  _cache[key] = result;
  return result ?? text;
}

/// The language the app is showing right now.
class LangScope extends InheritedWidget {
  const LangScope({super.key, required this.lang, required super.child});

  final AppLang lang;

  static AppLang of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<LangScope>()?.lang ??
      AppLang.en;

  @override
  bool updateShouldNotify(LangScope old) => old.lang != lang;
}

/// Translates [text] for the language in [context].
String tr(BuildContext context, String text) =>
    trIn(LangScope.of(context), text);

/// Drop-in replacement for Flutter's Text that translates its string.
class Text extends StatelessWidget {
  const Text(
    this.data, {
    super.key,
    this.style,
    this.textAlign,
    this.overflow,
    this.maxLines,
    this.softWrap,
    this.semanticsLabel,
    this.textDirection,
    this.textScaler,
  });

  final String data;
  final TextStyle? style;
  final TextAlign? textAlign;
  final TextOverflow? overflow;
  final int? maxLines;
  final bool? softWrap;
  final String? semanticsLabel;
  final TextDirection? textDirection;
  final TextScaler? textScaler;

  @override
  Widget build(BuildContext context) {
    final lang = LangScope.of(context);
    return m.Text(
      trIn(lang, data),
      style: style,
      textAlign: textAlign,
      overflow: overflow,
      maxLines: maxLines,
      softWrap: softWrap,
      semanticsLabel:
          semanticsLabel == null ? null : trIn(lang, semanticsLabel!),
      textDirection: textDirection,
      textScaler: textScaler,
    );
  }
}
