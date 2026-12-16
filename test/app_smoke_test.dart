import 'package:crossgym/data/food_photos.dart';
import 'package:crossgym/data/exercise_catalog.dart';
import 'package:crossgym/features/analysis/analysis_screen.dart';
import 'package:crossgym/features/timers/interval_timer_screen.dart';
import 'package:crossgym/features/nutrition/meal_prep_screen.dart';
import 'package:crossgym/features/plan/pain_sheet.dart';
import 'package:crossgym/data/interval_timer.dart';
import 'package:crossgym/features/assistant/assistant_screen.dart';
import 'package:crossgym/features/nutrition/voice_food_sheet.dart';
import 'package:crossgym/features/plan/wod_screen.dart';
import 'package:crossgym/features/plan/workout_session_screen.dart';
import 'package:crossgym/features/social/social_screen.dart';
import 'package:crossgym/core/theme.dart';
import 'package:crossgym/data/app_state.dart';
import 'package:crossgym/data/nutrition.dart';
import 'package:crossgym/data/models.dart';
import 'package:crossgym/data/injury.dart';
import 'package:crossgym/features/plan/block_builder_sheet.dart';
import 'package:crossgym/features/auth/auth_screen.dart';
import 'package:crossgym/features/home/dashboard_screen.dart';
import 'package:crossgym/features/nutrition/nutrition_screen.dart';
import 'package:crossgym/features/onboarding/onboarding_screen.dart';
import 'package:crossgym/features/plan/plan_screen.dart';
import 'package:crossgym/features/community/community_tab.dart';
import 'package:crossgym/features/rank/rank_widgets.dart';
import 'package:crossgym/features/records/records_screen.dart';
import 'package:crossgym/features/records/record_detail_screen.dart';
import 'package:crossgym/features/records/run_recorder_screen.dart';
import 'package:crossgym/features/records/route_export_screen.dart';
import 'package:crossgym/features/profile/connections_screen.dart';
import 'package:crossgym/features/profile/profile_screen.dart';
import 'package:crossgym/features/profile/settings_screen.dart';
import 'package:crossgym/features/store/store_screen.dart';
import 'package:crossgym/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Draws one screen at phone size and fails on any framework error.
/// Google Fonts cannot download in the test sandbox, so those are ignored.
void screenTest(String name, Widget Function() build,
    {String? expectText,
    bool signedIn = true,
    void Function(AppState)? setup,
    Future<void> Function(WidgetTester)? interact}) {
  testWidgets(name, (tester) async {
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    final errors = <String>[];
    final old = FlutterError.onError;
    FlutterError.onError = (d) {
      final t = d.toString();
      if (t.contains('google_fonts') ||
          t.contains('GoogleFonts') ||
          t.contains('fonts.gstatic')) {
        return;
      }
      errors.add(t.length > 1800 ? t.substring(0, 1800) : t);
    };
    addTearDown(() => FlutterError.onError = old);

    final state = AppState();
    if (signedIn) {
      state.continueAsGuest();
      state.saveProfile(const HealthProfile(
        sex: Sex.male,
        age: 30,
        heightCm: 175,
        weightKg: 72,
        sessionsPerWeek: 3,
        minutesPerSession: 45,
        types: {WorkoutType.gym},
        goal: Goal.maintain,
      ));
    }
    if (setup != null) setup(state);
    addTearDown(state.dispose);

    await tester.pumpWidget(AppScope(
      state: state,
      child: MaterialApp(
        theme: buildTheme(state.theme),
        home: Scaffold(body: SafeArea(child: build())),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));

    if (name == 'app shell with tabs') {
      final size = tester.getSize(find.byType(DashboardScreen));
      expect(size.height, greaterThan(400), reason: 'Hub page height');
      expect(size.width, greaterThan(300), reason: 'Hub page width');
    }
    if (expectText != null) {
      expect(find.text(expectText), findsOneWidget, reason: 'title text');
    }
    if (interact != null) await interact(tester);
    // ignore: avoid_print
    for (final e in errors) {
      // ignore: avoid_print
      print('APPERR[$name]: $e');
    }
    expect(errors, isEmpty, reason: errors.join('\n----\n'));
  }, timeout: const Timeout(Duration(seconds: 60)));
}

void main() {
  // Tests never reach the network.
  FoodPhotoService.instance = FoodPhotoService();

  screenTest('sign in screen', () => const AuthScreen(),
      expectText: 'Create your account', signedIn: false);
  screenTest('first-run questions', () => const OnboardingScreen(),
      expectText: 'About you');
  screenTest('Hub', () => const DashboardScreen(), expectText: 'Command hub');
  screenTest('Hub shows today\'s workout first', () => const DashboardScreen(),
      expectText: "Today's workout");
  void sample(AppState st) {
    st.addRecord(WorkoutLog(WorkoutType.running, DateTime.now(),
        id: 'r1', title: 'Run', durationSec: 1800, distanceM: 5000, avgHr: 150));
    st.addRecord(WorkoutLog(WorkoutType.gym,
        DateTime.now().subtract(const Duration(days: 40)), id: 'g1'));
  }

  screenTest('Hub with records', () => const DashboardScreen(),
      expectText: 'Command hub', setup: sample);
  screenTest('Records list', () => const RecordsScreen(),
      expectText: 'Records', setup: sample);
  screenTest('Records empty', () => const RecordsScreen(),
      expectText: 'No workouts yet');
  screenTest('Records running tab',
      () => const RecordsScreen(initialType: WorkoutType.running),
      expectText: 'Record a run', setup: sample);
  screenTest(
      'Record detail',
      () => RecordDetailScreen(
          log: WorkoutLog(WorkoutType.running, DateTime(2026, 11, 20),
              id: 'r2', title: 'Run', durationSec: 1800, distanceM: 5000)),
      expectText: 'Delete workout');
  screenTest(
      'Route export',
      () => RouteExportScreen(
          log: WorkoutLog(WorkoutType.running, DateTime(2026, 11, 20),
              id: 'r3',
              title: 'Run',
              durationSec: 1800,
              distanceM: 1112,
              route: const [
                GeoPoint(36.19, 44.01),
                GeoPoint(36.195, 44.012),
                GeoPoint(36.2, 44.01),
              ])),
      expectText: 'Export run');
  screenTest('Run recorder', () => const RunRecorderScreen(),
      expectText: 'Record a run');
  screenTest('Achievements', () => const AchievementsScreen(),
      expectText: 'Achievements', setup: sample);
  screenTest('Leaderboard',
      () => const Scaffold(body: SingleChildScrollView(child: LeaderboardView())),
      expectText: 'RANKING', setup: sample);
  screenTest('Train', () => const PlanScreen(), expectText: 'Training studio');
  screenTest('Train hides exercises until asked', () => const PlanScreen(),
      expectText: 'Training studio',
      setup: (s) => s.addToPlan(0, kExercises.first),
      interact: (tester) async {
    await tester.drag(find.byType(ListView).first, const Offset(0, -600));
    await tester.pump();
    expect(find.text(kExercises.first.name), findsNothing);
    await tester.tap(find.text('Show exercises (1)'));
    await tester.pump();
    expect(find.text('Hide exercises'), findsOneWidget);
  });
  screenTest('Assistant', () => const AssistantScreen(),
      expectText: 'Assistant', interact: (tester) async {
    await tester.tap(find.text('How many calories do I have left?'));
    await tester.pump();
    expect(find.textContaining('cal left'), findsOneWidget);
  });
  screenTest('Voice food sheet', () => VoiceFoodSheet(
          day: DateTime.now(),
          initialText: 'two boiled eggs and a plate of rice for lunch',
          autoListen: false),
      expectText: 'Add by voice', interact: (tester) async {
    expect(find.textContaining('Add 2 foods'), findsOneWidget);
  });
  screenTest('Block builder', () => const BlockBuilder(dayIndex: 0),
      expectText: 'Build a block', interact: (tester) async {
    await tester.tap(find.text('Burpee').first);
    await tester.pump();
    expect(find.textContaining('Add AMRAP 12 min with 1 exercise'),
        findsOneWidget);
    await tester.tap(find.text('EMOM'));
    await tester.pump();
    expect(find.textContaining('Add EMOM 12 min'), findsOneWidget);
  });
  screenTest('Timer setup', () => const IntervalTimerScreen(),
      expectText: 'Workout timer', interact: (tester) async {
    await tester.tap(find.text('Tabata'));
    await tester.pump();
    await tester.tap(find.text('Start timer'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('Get ready'), findsWidgets);
    await tester.tap(find.text('Pause'));
    await tester.pump();
    expect(find.text('Resume'), findsOneWidget);
  });
  screenTest('Timer running', () => TimerRunScreen(plan: amrapPlan(5)),
      expectText: 'AMRAP 5 min');
  screenTest('Meal prep', () => const MealPrepScreen(),
      expectText: 'Grocery list and meal prep', interact: (tester) async {
    await tester.tap(find.text('Make my plan'));
    await tester.pump();
    expect(find.textContaining('Average'), findsOneWidget);
    await tester.tap(find.text('Grocery'));
    await tester.pump();
    expect(find.textContaining('ticked'), findsOneWidget);
  });
  screenTest('Pain sheet', () => const PainSheet(dayIndex: 0),
      expectText: 'Pain and soreness',
      setup: (s) {
    s.addToPlan(0, exerciseBySlug('squat')!);
    s.setPain(const PainFlag(BodyArea.knee, PainSide.left));
  }, interact: (tester) async {
    await tester.drag(find.byType(SingleChildScrollView).first, const Offset(0, -300));
    await tester.pump();
    expect(find.textContaining('Squat'), findsWidgets);
  });
  screenTest('Progress analysis', () => const AnalysisScreen(),
      expectText: 'Progress analysis', interact: (tester) async {
    await tester.drag(find.byType(ListView).first, const Offset(0, -5000));
    await tester.pump();
    await tester.tap(find.text('Preview with sample data'));
    await tester.pump();
    await tester.drag(find.byType(ListView).first, const Offset(0, 5000));
    await tester.pump();
    expect(find.textContaining('Sample data'), findsOneWidget);
    await tester.tap(find.text('Years'));
    await tester.pump();
    expect(find.text('Compare years'.toUpperCase()), findsOneWidget);
  });
  screenTest('Workout session', () => const WorkoutSessionScreen(dayIndex: 0),
      expectText: 'Rest between sets',
      setup: (s) => s.addToPlan(0, kExercises.first),
      interact: (tester) async {
    await tester.tap(find.byTooltip('Mark set 1 done').first);
    await tester.pump(const Duration(seconds: 2));
    expect(find.textContaining('Rest  '), findsOneWidget);
    await tester.tap(find.text('Skip'));
    await tester.pump();
    expect(find.textContaining('Rest  '), findsNothing);
  });
  screenTest('WOD generator', () => const WodGeneratorScreen(),
      expectText: 'WOD generator');
  screenTest('Fuel', () => const NutritionScreen(embedded: true),
      expectText: 'Precision fuel');
  screenTest('Market', () => const StoreScreen(), expectText: 'Plan market');
  screenTest('Market view modes', () => const StoreScreen(),
      expectText: 'Plan market', interact: (tester) async {
    for (final label in ['Grid view', 'List view']) {
      await tester.tap(find.byTooltip(label));
      await tester.pump(const Duration(milliseconds: 300));
    }
  });
  screenTest('Community', () => const CommunityTab(),
      expectText: 'Followers');
  screenTest('Messages', () => const MessagesScreen(),
      expectText: 'Messages');
  screenTest('Profile', () => const ProfileScreen());
  screenTest('Settings', () => const SettingsScreen(), expectText: 'Settings');
  screenTest('Connections', () => const ConnectionsScreen(),
      expectText: 'Connections');
  screenTest('app shell with tabs', () => const AppShell(),
      expectText: 'Command hub');
  screenTest('whole app', () => const CrossGymApp(), expectText: 'Create your account');
}
