import 'package:flutter/material.dart' hide Text;
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:crossgym/core/i18n.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/theme.dart';
import 'core/shell_nav.dart';
import 'core/tokens.dart';
import 'core/widgets.dart';
import 'data/app_state.dart';
import 'features/auth/auth_screen.dart';
import 'features/home/dashboard_screen.dart';
import 'features/onboarding/onboarding_screen.dart';
import 'features/plan/plan_screen.dart';
import 'features/nutrition/nutrition_screen.dart';
import 'features/community/community_tab.dart';
import 'features/store/store_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SharedPreferences? prefs;
  try {
    prefs = await SharedPreferences.getInstance();
  } on Object {
    // Storage blocked (for example a private window): the app still runs,
    // it just won't remember anything after a reload.
    prefs = null;
  }
  runApp(CrossGymApp(prefs: prefs));
}

class CrossGymApp extends StatefulWidget {
  const CrossGymApp({super.key, this.prefs});

  final SharedPreferences? prefs;

  @override
  State<CrossGymApp> createState() => _CrossGymAppState();
}

class _CrossGymAppState extends State<CrossGymApp>
    with WidgetsBindingObserver {
  late final AppState _state = AppState(prefs: widget.prefs);

  /// Whether the light palette should be on, from the saved choice.
  bool get _wantLight => switch (_state.appearance) {
        AppearanceMode.dark => false,
        AppearanceMode.light => true,
        AppearanceMode.system =>
          WidgetsBinding.instance.platformDispatcher.platformBrightness ==
              Brightness.light,
      };

  @override
  void initState() {
    super.initState();
    AppPalette.light = _wantLight;
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangePlatformBrightness() {
    if (_state.appearance == AppearanceMode.system) setState(() {});
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _state.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      state: _state,
      child: ListenableBuilder(
        listenable: _state,
        builder: (context, _) {
          final light = _wantLight;
          if (AppPalette.light != light) {
            AppPalette.light = light;
            // Colors are read when drawn, so ask every widget to redraw.
            WidgetsBinding.instance.addPostFrameCallback((_) {
              WidgetsBinding.instance.reassembleApplication().ignore();
            });
          }
          final theme = buildTheme(_state.theme, light: light);
          final lang = _state.lang;
          return LangScope(
            lang: lang,
            child: MaterialApp(
            title: 'CrossGYM',
            locale: lang.locale,
            supportedLocales: [for (final l in AppLang.values) l.locale],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            debugShowCheckedModeBanner: false,
            theme: theme,
            darkTheme: theme,
            themeMode: light ? ThemeMode.light : ThemeMode.dark,
            builder: (context, child) => Directionality(
              textDirection: lang.rtl ? TextDirection.rtl : TextDirection.ltr,
              child: AmbientBackground(child: child ?? const SizedBox.shrink()),
            ),
            home: const AuthGate(),
            ),
          );
        },
      ),
    );
  }
}

/// Shows sign in, the first-run questions, or the app, depending on state.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    if (!state.isSignedIn) return const AuthScreen();
    if (state.needsOnboarding) return const OnboardingScreen();
    return const AppShell();
  }
}

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _index = 0;
  AppState? _state;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final s = AppScope.of(context);
    if (!identical(s, _state)) {
      _state?.removeListener(_announce);
      _state = s..addListener(_announce);
    }
  }

  @override
  void dispose() {
    _state?.removeListener(_announce);
    super.dispose();
  }

  /// Shows a message when a new medal is unlocked.
  void _announce() {
    final fresh = _state?.takeNewMedals() ?? const [];
    if (fresh.isEmpty || !mounted) return;
    final points = fresh.fold(0, (n, a) => n + a.points);
    final names = fresh.map((a) => a.title).join(', ');
    // Wait for the current frame so nothing is shown while the tree builds.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Medal unlocked: $names (+$points points)'),
      ));
    });
  }

  static const _pages = <Widget>[
    DashboardScreen(),
    PlanScreen(),
    NutritionScreen(embedded: true),
    StoreScreen(),
    CommunityTab(),
  ];

  void _go(int i) => setState(() => _index = i);

  @override
  Widget build(BuildContext context) {
    return ShellNav(
      go: _go,
      child: Scaffold(
        body: SafeArea(
          bottom: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1152),
              child: IndexedStack(index: _index, children: _pages),
            ),
          ),
        ),
        bottomNavigationBar: _NavBar(index: _index, onSelect: _go),
      ),
    );
  }
}

// ---- bottom bar --------------------------------------------------------------

class _NavBar extends StatelessWidget {
  const _NavBar({required this.index, required this.onSelect});

  final int index;
  final ValueChanged<int> onSelect;

  static const _items = <(IconData, String)>[
    (Icons.grid_view_rounded, 'Hub'),
    (Icons.bolt_rounded, 'Train'),
    (Icons.local_fire_department_rounded, 'Fuel'),
    (Icons.storefront_rounded, 'Market'),
    (Icons.groups_rounded, 'Community'),
  ];

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    final primary = Theme.of(context).colorScheme.primary;
    return Container(
      padding: EdgeInsets.fromLTRB(16, 10, 16, 14 + bottom),
      decoration: const BoxDecoration(
        color: AppColors.header,
        border: Border(top: BorderSide(color: AppColors.hairline)),
      ),
      // heightFactor 1: shrink to the bar's height. A plain Center would grow
      // to fill the whole screen and cover the pages.
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Row(
            children: [
              for (var i = 0; i < _items.length; i++)
                Expanded(
                  child: Semantics(
                  button: true,
                  selected: i == index,
                  label: _items[i].$2,
                  excludeSemantics: true,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => onSelect(i),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      margin: const EdgeInsets.symmetric(horizontal: 2),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 2, vertical: 8),
                      decoration: BoxDecoration(
                        color: i == index
                            ? primary.withValues(alpha: 0.12)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: i == index
                              ? primary.withValues(alpha: 0.35)
                              : Colors.transparent,
                        ),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            _items[i].$1,
                            size: 22,
                            color: i == index ? primary : AppColors.gray300,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _items[i].$2,
                            maxLines: 1,
                            softWrap: false,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight:
                                  i == index ? FontWeight.w700 : FontWeight.w500,
                              color: i == index ? primary : AppColors.gray300,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
