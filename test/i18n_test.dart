import 'package:crossgym/core/i18n.dart';
import 'package:crossgym/core/translations.dart';
import 'package:crossgym/data/app_state.dart';
import 'package:crossgym/features/auth/auth_screen.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('English stays as written', () {
    expect(trIn(AppLang.en, 'Sign in'), 'Sign in');
    expect(trIn(AppLang.ar, 'Something unknown'), 'Something unknown');
  });

  test('exact strings translate', () {
    expect(trIn(AppLang.ar, 'Sign in'), 'تسجيل الدخول');
    expect(trIn(AppLang.ckb, 'Language'), 'زمان');
    expect(trIn(AppLang.de, 'Settings'), 'Einstellungen');
  });

  test('templates keep their values and translate known words', () {
    expect(trIn(AppLang.es, '120 cal left'), 'Quedan 120 cal');
    expect(trIn(AppLang.fr, 'Goal: Today'), 'Objectif : Aujourd\'hui');
    expect(trIn(AppLang.de, 'Step 2 of 5'), 'Schritt 2 von 5');
  });

  test('every row has eight translations and the placeholders match', () {
    final slot = RegExp(r'\{\d+\}');
    kTranslations.forEach((key, row) {
      expect(row.length, 8, reason: key);
      final want = slot.allMatches(key).map((m) => m.group(0)).toSet();
      for (final t in row) {
        expect(slot.allMatches(t).map((m) => m.group(0)).toSet(), want,
            reason: '$key -> $t');
      }
    });
  });

  test('right-to-left languages are flagged', () {
    expect(AppLang.ar.rtl, isTrue);
    expect(AppLang.ckb.rtl, isTrue);
    expect(AppLang.en.rtl, isFalse);
    expect(AppLang.fromCode(null), AppLang.en);
    expect(AppLang.fromCode('de'), AppLang.de);
  });

  test('language defaults to English and can change', () {
    final s = AppState();
    expect(s.lang, AppLang.en);
    s.setLang(AppLang.ckb);
    expect(s.lang, AppLang.ckb);
    s.dispose();
  });

  testWidgets('picking a language on sign up translates the screen',
      (tester) async {
    tester.view.physicalSize = const Size(390 * 2, 1400 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final old = FlutterError.onError;
    FlutterError.onError = (d) {
      final t = d.toString();
      if (t.contains('google_fonts') || t.contains('fonts.gstatic')) return;
      old?.call(d);
    };
    addTearDown(() => FlutterError.onError = old);

    final state = AppState();
    addTearDown(state.dispose);
    await tester.pumpWidget(AppScope(
      state: state,
      child: ListenableBuilder(
        listenable: state,
        builder: (context, _) => LangScope(
          lang: state.lang,
          child: const MaterialApp(home: AuthScreen()),
        ),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Create your account'), findsOneWidget);

    await tester.tap(find.text('العربية'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('أنشئ حسابك'), findsOneWidget);
    expect(state.lang, AppLang.ar);
  });
}
