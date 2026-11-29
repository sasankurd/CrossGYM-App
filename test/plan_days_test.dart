import 'package:crossgym/data/app_state.dart';
import 'package:crossgym/data/exercise_catalog.dart';
import 'package:crossgym/data/models.dart';
import 'package:crossgym/data/program_templates.dart';
import 'package:flutter_test/flutter_test.dart';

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
}
