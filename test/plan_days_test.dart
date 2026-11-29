import 'dart:typed_data';

import 'package:crossgym/data/app_state.dart';
import 'package:crossgym/data/exercise_catalog.dart';
import 'package:crossgym/data/models.dart';
import 'package:crossgym/data/program_templates.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  AppState fresh() => AppState()..continueAsGuest();

  test('a new program starts with one day and days are added freely', () {
    final s = fresh();
    expect(s.activeProgram.days.length, 1);
    final i = s.addDay();
    expect(i, 1);
    s.renameDay(1, 'Pull day');
    s.setDayType(1, WorkoutType.gym);
    expect(s.activeProgram.days[1].name, 'Pull day');
    expect(s.activeProgram.days[1].effectiveType, WorkoutType.gym);
    s.removeDay(1);
    s.removeDay(0); // the last day stays
    expect(s.activeProgram.days.length, 1);
  });

  test('templates become numbered days, not weekdays', () {
    final s = fresh();
    s.addProgramFromTemplate(kProgramTemplates.first);
    final p = s.activeProgram;
    expect(p.days.length, kProgramTemplates.first.days.length);
    expect(p.days.first.name, 'Day 1');
    expect(p.days.every((d) => d.items.isNotEmpty), isTrue);
    expect(p.days.every((d) => d.type == kProgramTemplates.first.type), isTrue);
  });

  test('completing a day logs it with its name and moves up next', () {
    final s = fresh();
    s.addToPlan(0, kExercises.first);
    s.addDay();
    s.addToPlan(1, kExercises.first);
    expect(s.activeProgram.nextDay, 0);
    final t = s.completeDay(0);
    expect(t, isNotNull);
    expect(s.activeProgram.nextDay, 1);
    expect(s.records.first.title, 'My Program - Day 1');
    s.completeDay(1);
    expect(s.activeProgram.nextDay, 0); // wraps around
    expect(s.completeDay(5), isNull);
  });

  test('last week only counts the previous calendar week', () {
    final s = fresh();
    s.logWorkout(WorkoutType.gym); // today: not last week
    expect(s.lastWeekLogs, isEmpty);
  });

  test('bio, followers and following', () {
    final s = fresh();
    expect(s.followerUsers, isNotEmpty);
    expect(s.followingUsers, isEmpty);
    s.toggleFollow(s.otherUsers.first.id);
    expect(s.followingUsers.length, 1);
    s.setMyBio('Runner and lifter');
    expect(s.me.bio, 'Runner and lifter');
    s.setMyBio('  ');
    expect(s.me.bio, 'Add a bio');
  });

  test('a plan can carry a cover image', () {
    final s = fresh();
    s.publishPlan(
        title: 'T',
        description: 'D',
        type: WorkoutType.gym,
        weeks: 4,
        priceUsd: 0,
        image: null);
    expect(s.myPlans.first.image, isNull);
  });

  test('undo takes back a completed day', () {
    final s = fresh();
    s.addToPlan(0, kExercises.first);
    s.addDay();
    final before = s.records.length;
    s.completeDay(0);
    expect(s.records.length, before + 1);
    s.undoCompleteDay();
    expect(s.records.length, before);
    expect(s.activeProgram.nextDay, 0);
  });

  test('restoreToPlan puts an exercise back where it was', () {
    final s = fresh();
    s.addToPlan(0, kExercises[0]);
    s.addToPlan(0, kExercises[1]);
    final first = s.planFor(0).first;
    s.removeFromPlan(0, first);
    expect(s.planFor(0).length, 1);
    s.restoreToPlan(0, 0, first);
    expect(s.planFor(0).first.id, first.id);
  });

  test('plans survive a restart', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final a = AppState(prefs: prefs)..continueAsGuest();
    a.addToPlan(0, kExercises.first);
    final d = a.addDay();
    a.renameDay(d, 'Pull day');
    a.setDayType(d, WorkoutType.running);
    a.adjustReps(a.planFor(0).first.sets.first, 2);
    a.setNextDay(d);

    final b = AppState(prefs: prefs); // restores the saved session
    expect(b.activeProgram.days.length, 2);
    expect(b.activeProgram.days[1].name, 'Pull day');
    expect(b.activeProgram.days[1].type, WorkoutType.running);
    expect(b.activeProgram.nextDay, 1);
    expect(b.planFor(0).length, 1);
    expect(b.planFor(0).first.sets.first.reps, 12);
  });

  test('finishing a workout keeps its duration; rest time is limited', () {
    final s = fresh();
    s.addToPlan(0, kExercises.first);
    s.completeDay(0, durationSec: 1805);
    expect(s.records.first.durationSec, 1805);
    s.setRestSeconds(5);
    expect(s.restSeconds, 10);
    s.setRestSeconds(75);
    expect(s.restSeconds, 75);
  });

  test('a workout in progress survives a restart, paused', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final a = AppState(prefs: prefs)..continueAsGuest();
    a.addToPlan(0, kExercises.first);
    final id = a.planFor(0).first.id;
    final s = a.startSession(0);
    s.active = true;
    s.elapsed = 754;
    s.doneSets.add('$id:0');
    a.saveSession();

    final b = AppState(prefs: prefs);
    expect(b.session, isNotNull);
    expect(b.session!.elapsed, 754);
    expect(b.session!.doneSets, {'$id:0'});
    expect(b.session!.active, isFalse); // paused until resumed
    expect(b.sessionDayIndex, 0);

    b.completeDay(0, durationSec: 800);
    expect(b.session, isNull);
    expect(AppState(prefs: prefs).session, isNull);
  });

  test('cover photo is kept per account', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final a = AppState(prefs: prefs)..continueAsGuest();
    a.setMyCover(Uint8List.fromList([9, 8, 7]));
    expect(AppState(prefs: prefs).me.cover, Uint8List.fromList([9, 8, 7]));
    a.setMyCover(null);
    expect(AppState(prefs: prefs).me.cover, isNull);
  });
}
