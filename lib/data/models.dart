import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart' hide Text;

enum WorkoutType {
  running('Running', Icons.directions_run),
  gym('Gym', Icons.fitness_center),
  crossfit('CrossFit', Icons.bolt),
  pilates('Pilates', Icons.self_improvement),
  recovery('Recovery', Icons.spa);

  const WorkoutType(this.label, this.icon);
  final String label;
  final IconData icon;
}

/// One exercise. [slug] is also the file name of its drawing in assets/art.
/// [sub] is the sub-category shown as a pill in the exercise picker.
class Exercise {
  const Exercise(
    this.slug,
    this.type,
    this.sub, {
    this.label,
    this.photo,
    this.equipment,
    this.muscle,
  });

  final String slug;
  final WorkoutType type;
  final String sub;

  /// Display name for library exercises (the others derive it from [slug]).
  final String? label;

  /// Folder name of the photos online, for library exercises with no drawing.
  final String? photo;
  final String? equipment;
  final String? muscle;

  /// Address of photo [i] (0 = start, 1 = end position), or null.
  String? photoUrl(int i) => photo == null
      ? null
      : 'https://cdn.jsdelivr.net/gh/yuhonas/free-exercise-db@main/exercises/$photo/$i.jpg';

  String get name => label ?? slug
      .split('-')
      .map((w) => w.isEmpty ? w : '${w[0].toUpperCase()}${w.substring(1)}')
      .join(' ');
}

class AppUser {
  AppUser({
    required this.id,
    required this.name,
    required this.handle,
    required this.bio,
    required this.city,
    this.followers = 0,
    this.workouts = 0,
    this.seedPoints = 0,
    this.photo,
    this.cover,
  });

  final String id;
  String name;
  String handle;
  String bio;
  final String city;

  /// Followers shown on the profile (seed value for other users).
  int followers;
  int workouts;

  /// Achievement points of a demo user (yours are computed from your medals).
  final int seedPoints;

  /// Profile picture (a small PNG), or null to show the initial.
  Uint8List? photo;

  /// Cover picture behind the name on the profile (a PNG), or null.
  Uint8List? cover;
}

class Plan {
  const Plan({
    required this.id,
    required this.title,
    required this.description,
    required this.type,
    required this.weeks,
    required this.priceUsd,
    required this.sellerId,
    this.image,
  });

  final String id;
  final String title;
  final String description;
  final WorkoutType type;
  final int weeks;

  /// 0 means free.
  final double priceUsd;
  final String sellerId;

  /// Cover picture chosen by the seller, or null.
  final Uint8List? image;

  String get priceLabel =>
      priceUsd == 0 ? 'Free' : '\$${priceUsd.toStringAsFixed(2)}';
}

class ChatMessage {
  const ChatMessage({
    required this.fromId,
    required this.text,
    required this.sentAt,
  });

  final String fromId;
  final String text;
  final DateTime sentAt;
}

/// A point on a map, in degrees.
class GeoPoint {
  const GeoPoint(this.lat, this.lon);

  final double lat;
  final double lon;

  /// Stored as [lat, lon] rounded to 5 decimals (about one meter).
  List<double> toJson() => [_round5(lat), _round5(lon)];

  factory GeoPoint.fromJson(List<dynamic> j) =>
      GeoPoint((j[0] as num).toDouble(), (j[1] as num).toDouble());

  static double _round5(double v) => (v * 100000).round() / 100000;
}

/// One logged workout. Only [type] and [at] are always known; runs recorded
/// with GPS or imported from a watch also carry distance, time and a route.
/// The sets done for one exercise in a finished workout (for analysis).
class LoggedExercise {
  const LoggedExercise(this.slug, this.name, this.sets);

  final String slug;
  final String name;

  /// (reps, kg) per completed set.
  final List<(int, double)> sets;

  double get volume => sets.fold(0.0, (a, s) => a + s.$1 * s.$2);
  double get topKg => sets.fold(0.0, (a, s) => s.$2 > a ? s.$2 : a);

  Map<String, dynamic> toJson() => {
        's': slug,
        'n': name,
        'sets': [
          for (final s in sets) [s.$1, s.$2]
        ],
      };

  factory LoggedExercise.fromJson(Map<String, dynamic> j) => LoggedExercise(
        j['s'] as String,
        j['n'] as String,
        [
          for (final row in (j['sets'] as List<dynamic>))
            (
              ((row as List<dynamic>)[0] as num).toInt(),
              (row[1] as num).toDouble(),
            ),
        ],
      );
}

class WorkoutLog {
  const WorkoutLog(
    this.type,
    this.at, {
    this.id = '',
    this.title,
    this.durationSec,
    this.distanceM,
    this.avgHr,
    this.route = const <GeoPoint>[],
    this.source = 'logged',
    this.exercises = const <LoggedExercise>[],
  });

  final WorkoutType type;
  final DateTime at;
  final String id;
  final String? title;
  final int? durationSec;
  final double? distanceM;
  final int? avgHr;
  final List<GeoPoint> route;

  /// logged (tapped Log workout), plan (finished a plan day), gps (recorded
  /// in the app) or watch (imported from a watch file).
  final String source;

  /// Sets actually done, when the workout was run with Start workout.
  final List<LoggedExercise> exercises;

  String get displayTitle => title ?? '${type.label} workout';
  bool get hasRoute => route.length >= 2;

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type.name,
        'at': at.toIso8601String(),
        if (title != null) 'title': title,
        if (durationSec != null) 'dur': durationSec,
        if (distanceM != null) 'dist': distanceM,
        if (avgHr != null) 'hr': avgHr,
        if (route.isNotEmpty) 'route': [for (final p in route) p.toJson()],
        'src': source,
        if (exercises.isNotEmpty) 'ex': [for (final e in exercises) e.toJson()],
      };

  factory WorkoutLog.fromJson(Map<String, dynamic> j) => WorkoutLog(
        WorkoutType.values.byName(j['type'] as String),
        DateTime.parse(j['at'] as String),
        id: (j['id'] as String?) ?? '',
        title: j['title'] as String?,
        durationSec: (j['dur'] as num?)?.toInt(),
        distanceM: (j['dist'] as num?)?.toDouble(),
        avgHr: (j['hr'] as num?)?.toInt(),
        route: [
          for (final p in (j['route'] as List<dynamic>? ?? const []))
            GeoPoint.fromJson(p as List<dynamic>),
        ],
        source: (j['src'] as String?) ?? 'logged',
        exercises: [
          for (final e in (j['ex'] as List<dynamic>? ?? const []))
            LoggedExercise.fromJson(e as Map<String, dynamic>),
        ],
      );
}

enum MedalTier {
  bronze('Bronze', 10),
  silver('Silver', 25),
  gold('Gold', 50),
  diamond('Diamond', 100);

  const MedalTier(this.label, this.points);
  final String label;

  /// Achievement points earned for unlocking a medal of this tier.
  final int points;
}

class Achievement {
  const Achievement({
    required this.title,
    required this.description,
    required this.icon,
    required this.goal,
    required this.progress,
    required this.tier,
  });

  final String title;
  final String description;
  final IconData icon;
  final int goal;
  final int progress;
  final MedalTier tier;

  int get points => tier.points;
  bool get unlocked => progress >= goal;
  double get fraction => progress >= goal ? 1.0 : progress / goal;
}

/// One set inside a planned exercise.
class SetEntry {
  SetEntry({this.reps = 10, this.kg = 0});

  int reps;
  double kg;
}

class PlannedExercise {
  PlannedExercise({
    required this.id,
    required this.exercise,
    this.title,
    this.note,
    this.blockMode,
    this.blockMinutes = 0,
  }) : sets = [SetEntry(), SetEntry(), SetEntry()];

  final int id;
  final Exercise exercise;

  /// Replaces the exercise name (used for generated workouts).
  final String? title;

  /// Free text shown instead of sets, for a generated workout.
  final String? note;
  bool get isWod => note != null;

  /// Set when this card is a grouped AMRAP or EMOM block ('amrap'/'emom').
  final String? blockMode;
  final int blockMinutes;
  final List<SetEntry> sets;

  /// Whether the sets are revealed (the star is on).
  bool open = false;
}

/// One training day of a program. Days are not tied to weekdays: you make
/// as many as you like, name them and pick what kind of session each is.
class PlanDay {
  PlanDay({required this.id, required this.name, this.type});

  final String id;
  String name;

  /// What this day is (Gym, Running...). When null it follows the exercises.
  WorkoutType? type;
  final List<PlannedExercise> items = [];

  /// The type chosen for the day, or the most common one among its exercises.
  WorkoutType get effectiveType {
    final chosen = type;
    if (chosen != null) return chosen;
    if (items.isEmpty) return WorkoutType.gym;
    final counts = <WorkoutType, int>{};
    for (final p in items) {
      counts[p.exercise.type] = (counts[p.exercise.type] ?? 0) + 1;
    }
    var best = items.first.exercise.type;
    counts.forEach((t, c) {
      if (c > counts[best]!) best = t;
    });
    return best;
  }
}

/// A named training program: an ordered list of days you work through.
class Program {
  Program({
    required this.id,
    required this.name,
    this.description = '',
    List<PlanDay>? days,
  }) : days = days ?? [PlanDay(id: '$id-d1', name: 'Day 1')];

  final String id;
  String name;
  String description;
  final List<PlanDay> days;

  /// Index of the day to do next. Completing a day moves it forward.
  int nextDay = 0;

  PlanDay get upNext => days[nextDay.clamp(0, days.length - 1)];

  int get exerciseCount => days.fold(0, (sum, d) => sum + d.items.length);
  int get trainingDays => days.where((d) => d.items.isNotEmpty).length;
}

enum AttachmentKind { plan, pr }

class PostAttachment {
  const PostAttachment({
    required this.kind,
    required this.title,
    required this.detail,
  });

  final AttachmentKind kind;
  final String title;
  final String detail;

  Map<String, dynamic> toJson() =>
      {'kind': kind.name, 'title': title, 'detail': detail};

  factory PostAttachment.fromJson(Map<String, dynamic> j) => PostAttachment(
        kind: AttachmentKind.values.byName(j['kind'] as String),
        title: j['title'] as String,
        detail: j['detail'] as String,
      );
}

class Post {
  const Post({
    required this.id,
    required this.authorId,
    required this.text,
    required this.createdAt,
    this.attachment,
    this.baseLikes = 0,
    this.image,
  });

  final String id;
  final String authorId;
  final String text;
  final DateTime createdAt;
  final PostAttachment? attachment;
  final int baseLikes;

  /// An attached photo (a small PNG).
  final Uint8List? image;

  Map<String, dynamic> toJson() => {
        'id': id,
        'author': authorId,
        'text': text,
        'at': createdAt.toIso8601String(),
        if (attachment != null) 'att': attachment!.toJson(),
        if (image != null) 'img': base64Encode(image!),
      };

  factory Post.fromJson(Map<String, dynamic> j) => Post(
        id: j['id'] as String,
        authorId: j['author'] as String,
        text: j['text'] as String,
        createdAt: DateTime.parse(j['at'] as String),
        attachment: j['att'] == null
            ? null
            : PostAttachment.fromJson(j['att'] as Map<String, dynamic>),
        image: j['img'] == null ? null : base64Decode(j['img'] as String),
      );
}

/// A comment under a post.
class Comment {
  const Comment({
    required this.id,
    required this.postId,
    required this.authorId,
    required this.text,
    required this.at,
  });

  final String id;
  final String postId;
  final String authorId;
  final String text;
  final DateTime at;

  Map<String, dynamic> toJson() => {
        'id': id,
        'post': postId,
        'author': authorId,
        'text': text,
        'at': at.toIso8601String(),
      };

  factory Comment.fromJson(Map<String, dynamic> j) => Comment(
        id: j['id'] as String,
        postId: j['post'] as String,
        authorId: j['author'] as String,
        text: j['text'] as String,
        at: DateTime.parse(j['at'] as String),
      );
}

/// A workout in progress on one plan day. Saved on the device so closing the
/// tab only pauses it: the clock stays where it was until it is resumed.
class WorkoutSession {
  WorkoutSession({
    required this.programId,
    required this.dayId,
    this.elapsed = 0,
    Set<String>? doneSets,
    Set<int>? doneWod,
  })  : doneSets = doneSets ?? {},
        doneWod = doneWod ?? {};

  final String programId;
  final String dayId;

  /// Seconds of workout time so far, not counting paused time.
  int elapsed;

  /// Ticked sets, as "plannedExerciseId:setIndex".
  final Set<String> doneSets;
  final Set<int> doneWod;

  /// True while a workout screen is running the clock. Not saved: a session
  /// loaded from storage always starts paused.
  bool active = false;

  Map<String, dynamic> toJson() => {
        'p': programId,
        'd': dayId,
        'e': elapsed,
        's': doneSets.toList(),
        'w': doneWod.toList(),
      };

  factory WorkoutSession.fromJson(Map<String, dynamic> j) => WorkoutSession(
        programId: j['p'] as String,
        dayId: j['d'] as String,
        elapsed: (j['e'] as num).toInt(),
        doneSets: {for (final x in j['s'] as List<dynamic>) x as String},
        doneWod: {for (final x in j['w'] as List<dynamic>) (x as num).toInt()},
      );
}
