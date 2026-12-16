import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart' hide Text;
import 'package:crossgym/core/i18n.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/tokens.dart';
import 'accounts.dart';
import 'block.dart';
import 'exercise_catalog.dart';
import 'injury.dart';
import 'models.dart';
import 'nutrition.dart';
import 'program_templates.dart';
import 'rank.dart';
import 'wod.dart';
import 'watch/heart_rate.dart';
import 'watch/watch_link.dart';

/// In-memory app state with seed data.
///
/// Follow, messages, posts and the store are local only for now. Replace this
/// class with repositories backed by a real service (see docs/BACKEND.md).
class AppState extends ChangeNotifier {
  AppState({SharedPreferences? prefs, HeartRateSource? heartRate})
      : _prefs = prefs,
        watch = WatchLink(source: heartRate) {
    lang = AppLang.fromCode(_prefs?.getString('lang'));
    appearance = AppearanceMode.fromName(_prefs?.getString('appearance'));
    _loadAccounts();
    _seed();
    _restoreSession();
  }

  static const String meId = 'me';

  /// The language the app is shown in. English until the person picks another.
  late AppLang lang;

  /// Changes the language and remembers it on this device.
  void setLang(AppLang value) {
    if (value == lang) return;
    lang = value;
    _prefs?.setString('lang', value.code);
    notifyListeners();
  }

  final SharedPreferences? _prefs;

  /// The heart-rate watch connection and its live readings.
  final WatchLink watch;
  late AppUser me;
  final Map<String, AppUser> _users = {};
  final List<Plan> _plans = [];
  final Set<String> _following = {};

  /// Demo followers: in this prototype other accounts are simulated.
  final Set<String> _myFollowers = {};
  final Set<String> _purchasedPlanIds = {};
  final Map<String, List<ChatMessage>> _chats = {};
  final List<WorkoutLog> _logs = [];
  final List<Post> _posts = [];
  final Set<String> _likedPostIds = {};
  final Map<String, List<Comment>> _comments = {};
  final Set<String> _seenMedals = {};
  int _nextCommentNumber = 1;
  final List<Program> _programs = [];
  String _activeProgramId = '';
  int _themeIndex = 0;
  int _nextPlanNumber = 100;
  int _nextPostNumber = 100;
  int _nextPlannedId = 1;
  int _nextDayNumber = 2;
  int _nextProgramNumber = 2;

  // ---- accounts (demo: stored in this browser only) -------------------------

  final List<AuthAccount> _accounts = [];
  AuthAccount? _account;
  HealthProfile? _profile;
  final List<FoodEntry> _foods = [];

  AuthAccount? get account => _account;
  bool get isSignedIn => _account != null;
  bool get isGuest => _account?.isGuest ?? false;
  bool get needsOnboarding => isSignedIn && _profile == null;
  HealthProfile? get profile => _profile;

  void _loadAccounts() {
    final raw = _prefs?.getString('accounts');
    if (raw == null) return;
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      _accounts.addAll([
        for (final j in list) AuthAccount.fromJson(j as Map<String, dynamic>),
      ]);
    } on Object {
      _accounts.clear();
    }
  }

  void _saveAccounts() => _prefs?.setString(
        'accounts',
        jsonEncode([for (final a in _accounts) a.toJson()]),
      );

  void _restoreSession() {
    final id = _prefs?.getString('session');
    if (id == null) return;
    for (final a in _accounts) {
      if (a.id == id) {
        _activate(a);
        return;
      }
    }
  }

  static String _handleFor(AuthAccount a) {
    final base = a.email.isNotEmpty ? a.email.split('@').first : a.name;
    final clean = base.toLowerCase().replaceAll(RegExp(r'[^a-z0-9._]'), '');
    return clean.isEmpty ? a.provider : clean;
  }

  void _activate(AuthAccount a) {
    _account = a;
    _prefs?.setString('session', a.id);
    me.name = a.name;
    me.handle = _handleFor(a);
    _profile = null;
    _foods.clear();
    final rawProfile = _prefs?.getString('profile:${a.id}');
    if (rawProfile != null) {
      try {
        _profile = HealthProfile.fromJson(
            jsonDecode(rawProfile) as Map<String, dynamic>);
      } on Object {
        _profile = null;
      }
    }
    _logs.clear();
    final rawLogs = _prefs?.getString('logs:${a.id}');
    if (rawLogs != null) {
      try {
        _logs.addAll([
          for (final j in jsonDecode(rawLogs) as List<dynamic>)
            WorkoutLog.fromJson(j as Map<String, dynamic>),
        ]);
        _logs.sort((x, y) => x.at.compareTo(y.at));
        me.workouts = _logs.length;
      } on Object {
        _logs.clear();
      }
    }
    final rawFoods = _prefs?.getString('foods:${a.id}');
    if (rawFoods != null) {
      try {
        _foods.addAll([
          for (final j in jsonDecode(rawFoods) as List<dynamic>)
            FoodEntry.fromJson(j as Map<String, dynamic>),
        ]);
      } on Object {
        _foods.clear();
      }
    }
    _loadSocial(a.id);
    _loadPrograms(a.id);
    _loadSession(a.id);
    _loadPain(a.id);
    notifyListeners();
  }

  /// Loads this account's photo, posts, comments and seen medals.
  void _loadSocial(String id) {
    me.photo = null;
    me.cover = null;
    final coverRaw = _prefs?.getString('cover:$id');
    if (coverRaw != null) {
      try {
        me.cover = base64Decode(coverRaw);
      } on Object {
        me.cover = null;
      }
    }
    _loadFoodPhotos(id);
    final savedBio = _prefs?.getString('bio:$id');
    if (savedBio != null && savedBio.trim().isNotEmpty) me.bio = savedBio;
    _posts.removeWhere((p) => p.authorId == meId);
    for (final list in _comments.values) {
      list.removeWhere((c) => c.authorId == meId);
    }
    final photo = _prefs?.getString('photo:$id');
    if (photo != null) {
      try {
        me.photo = base64Decode(photo);
      } on Object {
        me.photo = null;
      }
    }
    final rawPosts = _prefs?.getString('posts:$id');
    if (rawPosts != null) {
      try {
        for (final j in jsonDecode(rawPosts) as List<dynamic>) {
          _posts.add(Post.fromJson(j as Map<String, dynamic>));
        }
      } on Object {
        _posts.removeWhere((p) => p.authorId == meId);
      }
    }
    final rawComments = _prefs?.getString('comments:$id');
    if (rawComments != null) {
      try {
        for (final j in jsonDecode(rawComments) as List<dynamic>) {
          final c = Comment.fromJson(j as Map<String, dynamic>);
          _comments.putIfAbsent(c.postId, () => []).add(c);
        }
      } on Object {
        // Ignore unreadable comments.
      }
    }
    final rawLikes = _prefs?.getString('likes:$id');
    _likedPostIds.clear();
    if (rawLikes != null) {
      try {
        _likedPostIds.addAll((jsonDecode(rawLikes) as List<dynamic>).cast<String>());
      } on Object {
        _likedPostIds.clear();
      }
    }
    _seenMedals.clear();
    final rawSeen = _prefs?.getString('seen:$id');
    if (rawSeen != null) {
      try {
        _seenMedals.addAll((jsonDecode(rawSeen) as List<dynamic>).cast<String>());
      } on Object {
        _seenMedals.clear();
      }
    } else {
      // First time on this account: do not announce medals already earned.
      _seenMedals.addAll(
          [for (final a in achievements) if (a.unlocked) a.title]);
      _saveSeen();
    }
  }

  /// Returns an error message, or null when the account was created.
  String? signUpWithEmail({
    required String name,
    required String email,
    required String password,
  }) {
    final cleanName = name.trim();
    final cleanEmail = email.trim().toLowerCase();
    if (cleanName.isEmpty) return 'Enter your name.';
    if (!looksLikeEmail(cleanEmail)) return 'Enter a valid email address.';
    if (password.length < 8) return 'Use at least 8 characters for the password.';
    if (_accounts.any((a) => a.provider == 'email' && a.email == cleanEmail)) {
      return 'An account with this email already exists. Sign in instead.';
    }
    final salt = newSalt();
    final account = AuthAccount(
      id: 'email:$cleanEmail',
      name: cleanName,
      provider: 'email',
      email: cleanEmail,
      salt: salt,
      hash: hashPassword(password, salt),
    );
    _accounts.add(account);
    _saveAccounts();
    _activate(account);
    return null;
  }

  /// Returns an error message, or null when signed in.
  String? signInWithEmail(String email, String password) {
    final cleanEmail = email.trim().toLowerCase();
    for (final a in _accounts) {
      if (a.provider == 'email' &&
          a.email == cleanEmail &&
          a.hash == hashPassword(password, a.salt)) {
        _activate(a);
        return null;
      }
    }
    return 'Email or password is incorrect.';
  }

  /// Simulated Apple, Google or Facebook sign-in. No real provider is called.
  void signInDemo(String provider) {
    final existing = _accounts.where((a) => a.id == provider);
    if (existing.isNotEmpty) {
      _activate(existing.first);
      return;
    }
    final label = switch (provider) {
      'apple' => 'Apple',
      'google' => 'Google',
      _ => 'Facebook',
    };
    final account =
        AuthAccount(id: provider, name: '$label user', provider: provider);
    _accounts.add(account);
    _saveAccounts();
    _activate(account);
  }

  void continueAsGuest() {
    final existing = _accounts.where((a) => a.id == 'guest');
    if (existing.isNotEmpty) {
      _activate(existing.first);
      return;
    }
    const guest = AuthAccount(id: 'guest', name: 'Guest', provider: 'guest');
    _accounts.add(guest);
    _saveAccounts();
    _activate(guest);
  }

  void signOut() {
    _account = null;
    _profile = null;
    _foods.clear();
    _prefs?.remove('session');
    watch.disconnect();
    _resetWorld();
    notifyListeners();
  }

  /// Clears everything that belongs to the signed-in person.
  void _resetWorld() {
    _users.clear();
    _plans.clear();
    _following.clear();
    _purchasedPlanIds.clear();
    _chats.clear();
    _logs.clear();
    _posts.clear();
    _likedPostIds.clear();
    _comments.clear();
    _seenMedals.clear();
    _programs.clear();
    _activeProgramId = '';
    _nextPlannedId = 1;
    _nextDayNumber = 2;
    _nextProgramNumber = 2;
    _myFollowers.clear();
    _seed();
  }

  void saveProfile(HealthProfile p) {
    _profile = p;
    final id = _account?.id;
    if (id != null) _prefs?.setString('profile:$id', jsonEncode(p.toJson()));
    notifyListeners();
  }

  // ---- calorie tracker -------------------------------------------------------

  List<FoodEntry> foodsOn(DateTime day) {
    final d = DateUtils.dateOnly(day);
    final list = _foods.where((f) => DateUtils.dateOnly(f.at) == d).toList();
    list.sort((a, b) => a.at.compareTo(b.at));
    return list;
  }

  int caloriesOn(DateTime day) =>
      foodsOn(day).fold(0, (sum, f) => sum + f.kcal);
  double proteinOn(DateTime day) =>
      foodsOn(day).fold(0.0, (sum, f) => sum + f.protein);
  double carbsOn(DateTime day) =>
      foodsOn(day).fold(0.0, (sum, f) => sum + f.carbs);
  double fatOn(DateTime day) =>
      foodsOn(day).fold(0.0, (sum, f) => sum + f.fat);

  void _saveFoods() {
    final id = _account?.id;
    if (id == null) return;
    _prefs?.setString(
        'foods:$id', jsonEncode([for (final f in _foods) f.toJson()]));
  }

  void addFood({
    required String name,
    required int kcal,
    required Meal meal,
    double protein = 0,
    double carbs = 0,
    double fat = 0,
    String? emoji,
    String? food,
    DateTime? at,
  }) {
    final trimmed = name.trim();
    if (trimmed.isEmpty || kcal <= 0) return;
    final when = at ?? DateTime.now();
    _foods.add(FoodEntry(
      id: 'f${when.microsecondsSinceEpoch}-${_foods.length}',
      name: trimmed,
      kcal: kcal,
      protein: protein,
      carbs: carbs,
      fat: fat,
      meal: meal,
      at: when,
      emoji: emoji,
      food: food,
    ));
    _saveFoods();
    notifyListeners();
  }

  /// Your own pictures of foods, by food name. Saved per account.
  final Map<String, Uint8List> _foodPhotos = {};

  Uint8List? foodPhotoOf(String foodName) => _foodPhotos[foodName];

  /// Sets (or with null, removes) your picture of a food. Keeps the 40 most
  /// recent so the saved data stays small.
  void setFoodPhoto(String foodName, Uint8List? png) {
    if (png == null) {
      _foodPhotos.remove(foodName);
    } else {
      _foodPhotos.remove(foodName);
      _foodPhotos[foodName] = png;
      while (_foodPhotos.length > 40) {
        _foodPhotos.remove(_foodPhotos.keys.first);
      }
    }
    final id = _account?.id;
    if (id != null) {
      try {
        _prefs?.setString('foodphotos:$id', jsonEncode({
          for (final e in _foodPhotos.entries) e.key: base64Encode(e.value),
        }));
      } on Object {
        // Storage full: the picture stays for this session only.
      }
    }
    notifyListeners();
  }

  void _loadFoodPhotos(String id) {
    _foodPhotos.clear();
    final raw = _prefs?.getString('foodphotos:$id');
    if (raw == null) return;
    try {
      (jsonDecode(raw) as Map<String, dynamic>).forEach((k, v) {
        _foodPhotos[k] = base64Decode(v as String);
      });
    } on Object {
      _foodPhotos.clear();
    }
  }

  void removeFood(String id) {
    _foods.removeWhere((f) => f.id == id);
    _saveFoods();
    notifyListeners();
  }

  @override
  void dispose() {
    watch.dispose();
    super.dispose();
  }

  // ---- theme ---------------------------------------------------------------

  int get themeIndex => _themeIndex;
  AnimeTheme get theme => kAnimeThemes[_themeIndex];

  /// Dark, light, or follow the phone. Dark until the person chooses.
  late AppearanceMode appearance;

  void setAppearance(AppearanceMode value) {
    if (value == appearance) return;
    appearance = value;
    _prefs?.setString('appearance', value.name);
    notifyListeners();
  }

  void setTheme(int index) {
    if (index < 0 || index >= kAnimeThemes.length) return;
    _themeIndex = index;
    notifyListeners();
  }

  // ---- users, store, follow ------------------------------------------------

  List<AppUser> get otherUsers => _users.values.toList();
  AppUser? userById(String id) => id == meId ? me : _users[id];
  List<Plan> get allPlans => List.unmodifiable(_plans);
  List<Plan> get myPlans =>
      _plans.where((p) => p.sellerId == meId).toList(growable: false);
  List<Plan> get purchasedPlans => _plans
      .where((p) => _purchasedPlanIds.contains(p.id))
      .toList(growable: false);

  List<AppUser> get followingUsers => [
        for (final id in _following)
          if (_users[id] != null) _users[id]!,
      ];
  List<AppUser> get followerUsers => [
        for (final id in _myFollowers)
          if (_users[id] != null) _users[id]!,
      ];

  /// Sets (or with null, removes) the cover picture behind your name.
  void setMyCover(Uint8List? png) {
    me.cover = png;
    final id = _account?.id;
    if (id != null) {
      try {
        if (png == null) {
          _prefs?.remove('cover:$id');
        } else {
          _prefs?.setString('cover:$id', base64Encode(png));
        }
      } on Object {
        // Storage full: the cover stays for this session only.
      }
    }
    notifyListeners();
  }

  void setMyBio(String bio) {
    final trimmed = bio.trim();
    me.bio = trimmed.isEmpty ? 'Add a bio' : trimmed;
    final id = _account?.id;
    if (id != null) _prefs?.setString('bio:$id', trimmed);
    notifyListeners();
  }

  bool isFollowing(String userId) => _following.contains(userId);
  int get followingCount => _following.length;
  bool owns(Plan p) => p.sellerId == meId || _purchasedPlanIds.contains(p.id);

  // ---- training stats (all computed from the workout log) ------------------

  int get totalWorkouts => _logs.length;
  int workoutsOf(WorkoutType t) => _logs.where((l) => l.type == t).length;

  /// Consecutive days with at least one session, ending today or yesterday.
  int get streakDays {
    final days = _logs.map((l) => DateUtils.dateOnly(l.at)).toSet();
    var day = DateUtils.dateOnly(DateTime.now());
    if (!days.contains(day)) day = day.subtract(const Duration(days: 1));
    var n = 0;
    while (days.contains(day)) {
      n++;
      day = day.subtract(const Duration(days: 1));
    }
    return n;
  }

  /// Rough readiness estimate from how much you trained in the last 48 hours.
  /// This is not a physiological measurement.
  double get readiness {
    final now = DateTime.now();
    var load = 0.0;
    for (final l in _logs) {
      final hours = now.difference(l.at).inHours;
      if (hours < 24) {
        load += 18;
      } else if (hours < 48) {
        load += 8;
      }
    }
    return math.max(35.0, 100.0 - load) / 100.0;
  }

  /// Time left in the 6 hour recovery window after the last session.
  Duration? get shieldRemaining {
    if (_logs.isEmpty) return null;
    const window = Duration(hours: 6);
    final since = DateTime.now().difference(_logs.last.at);
    return since < window ? window - since : null;
  }

  /// Sessions per day for the last 7 days, oldest first, today last.
  List<int> get weekCounts {
    final today = DateUtils.dateOnly(DateTime.now());
    return [
      for (var i = 6; i >= 0; i--)
        _logs
            .where((l) =>
                DateUtils.dateOnly(l.at) ==
                today.subtract(Duration(days: i)))
            .length,
    ];
  }

  int get xp => totalWorkouts * 50 + _following.length * 5;
  int get level => 1 + xp ~/ 250;
  double get levelProgress => (xp % 250) / 250;

  /// The workout type trained least over the last 7 days.
  WorkoutType get leastTrainedType {
    final cutoff = DateTime.now().subtract(const Duration(days: 7));
    final pool = (_profile?.types.isNotEmpty ?? false)
        ? WorkoutType.values.where(_profile!.types.contains).toList()
        : WorkoutType.values;
    var best = pool.first;
    var fewest = 1 << 30;
    for (final t in pool) {
      final count =
          _logs.where((l) => l.type == t && l.at.isAfter(cutoff)).length;
      if (count < fewest) {
        fewest = count;
        best = t;
      }
    }
    return best;
  }

  /// Total distance of recorded and imported runs, in kilometers.
  double get totalKm =>
      _logs.fold<double>(0, (n, l) => n + (l.distanceM ?? 0)) / 1000;

  /// How many different days you logged food on.
  int get foodDaysLogged =>
      _foods.map((f) => DateUtils.dateOnly(f.at)).toSet().length;

  int get mappedRuns => _logs.where((l) => l.hasRoute).length;

  List<Achievement> get achievements {
    Achievement a(String title, String description, IconData icon, int goal,
            int progress, MedalTier tier) =>
        Achievement(
          title: title,
          description: description,
          icon: icon,
          goal: goal,
          progress: progress,
          tier: tier,
        );
    final w = totalWorkouts;
    return [
      // Workouts
      a('First step', 'Log your first workout', Icons.flag, 1, w, MedalTier.bronze),
      a('Getting serious', 'Log 10 workouts', Icons.local_fire_department, 10, w, MedalTier.silver),
      a('Machine', 'Log 50 workouts', Icons.military_tech, 50, w, MedalTier.gold),
      a('Century', 'Log 100 workouts', Icons.looks_one, 100, w, MedalTier.gold),
      a('Legend', 'Log 200 workouts', Icons.diamond, 200, w, MedalTier.diamond),
      // Consistency
      a('On a roll', 'Train 7 days in a row', Icons.calendar_month, 7, streakDays, MedalTier.silver),
      a('Unstoppable', 'Train 30 days in a row', Icons.event_available, 30, streakDays, MedalTier.gold),
      // Training types
      a('Road runner', 'Log 5 running workouts', Icons.directions_run, 5, workoutsOf(WorkoutType.running), MedalTier.bronze),
      a('Iron regular', 'Log 5 gym workouts', Icons.fitness_center, 5, workoutsOf(WorkoutType.gym), MedalTier.bronze),
      a('Box regular', 'Log 5 CrossFit workouts', Icons.bolt, 5, workoutsOf(WorkoutType.crossfit), MedalTier.silver),
      a('Core strength', 'Log 5 Pilates workouts', Icons.self_improvement, 5, workoutsOf(WorkoutType.pilates), MedalTier.bronze),
      a('Recovery habit', 'Log 5 recovery sessions', Icons.spa, 5, workoutsOf(WorkoutType.recovery), MedalTier.bronze),
      a('Well rounded', 'Try all five workout types', Icons.donut_large, WorkoutType.values.length,
          WorkoutType.values.where((t) => workoutsOf(t) > 0).length, MedalTier.gold),
      // Distance and maps
      a('Mapped', 'Save a run with a map', Icons.map, 1, mappedRuns, MedalTier.bronze),
      a('First 5 km', 'Run 5 km in total', Icons.route, 5, totalKm.floor(), MedalTier.bronze),
      a('Marathon total', 'Run 42 km in total', Icons.timeline, 42, totalKm.floor(), MedalTier.silver),
      a('Hundred club', 'Run 100 km in total', Icons.landscape, 100, totalKm.floor(), MedalTier.gold),
      a('Around the block x500', 'Run 500 km in total', Icons.public, 500, totalKm.floor(), MedalTier.diamond),
      // Fuel
      a('Fuel logger', 'Log food on 3 different days', Icons.restaurant, 3, foodDaysLogged, MedalTier.bronze),
      a('Consistent eater', 'Log food on 14 different days', Icons.restaurant_menu, 14, foodDaysLogged, MedalTier.silver),
      // Community
      a('Face of the app', 'Add a profile picture', Icons.account_circle, 1, me.photo == null ? 0 : 1, MedalTier.bronze),
      a('First post', 'Share your first post', Icons.edit, 1, myPostCount, MedalTier.bronze),
      a('Social', 'Follow 3 people', Icons.group, 3, _following.length, MedalTier.bronze),
      a('Conversation starter', 'Write 5 comments', Icons.chat_bubble, 5, myCommentCount, MedalTier.bronze),
      a('Coach', 'Publish a plan in the store', Icons.storefront, 1, myPlans.length, MedalTier.silver),
    ];
  }

  // ---- messages ------------------------------------------------------------

  List<ChatMessage> chatWith(String userId) =>
      List.unmodifiable(_chats[userId] ?? const []);

  /// User ids that have a conversation, most recent first.
  List<String> get conversationIds {
    final ids = _chats.keys.where((k) => _chats[k]!.isNotEmpty).toList();
    ids.sort(
        (a, b) => _chats[b]!.last.sentAt.compareTo(_chats[a]!.last.sentAt));
    return ids;
  }

  // ---- posts ---------------------------------------------------------------

  List<Post> get feed {
    final list = [..._posts];
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  List<Post> postsBy(String userId) =>
      feed.where((p) => p.authorId == userId).toList();

  bool isLiked(Post p) => _likedPostIds.contains(p.id);
  int likesOf(Post p) => p.baseLikes + (_likedPostIds.contains(p.id) ? 1 : 0);

  void toggleLike(Post p) {
    if (!_likedPostIds.remove(p.id)) _likedPostIds.add(p.id);
    final id = _account?.id;
    if (id != null) _prefs?.setString('likes:$id', jsonEncode(_likedPostIds.toList()));
    notifyListeners();
  }

  /// Posts from the people you follow, newest first.
  List<Post> get followingFeed =>
      feed.where((p) => p.authorId == meId || _following.contains(p.authorId)).toList();

  void addPost(String text, PostAttachment? attachment, {Uint8List? image}) {
    final trimmed = text.trim();
    if (trimmed.isEmpty && attachment == null && image == null) return;
    _posts.add(Post(
      id: 'post${DateTime.now().microsecondsSinceEpoch}-${_nextPostNumber++}',
      authorId: meId,
      text: trimmed,
      createdAt: DateTime.now(),
      attachment: attachment,
      image: image,
    ));
    _saveMyPosts();
    notifyListeners();
  }

  void deletePost(Post p) {
    if (p.authorId != meId) return;
    _posts.removeWhere((x) => x.id == p.id);
    _comments.remove(p.id);
    _saveMyPosts();
    _saveMyComments();
    notifyListeners();
  }

  int get myPostCount => _posts.where((p) => p.authorId == meId).length;

  void _saveMyPosts() {
    final id = _account?.id;
    if (id == null) return;
    _prefs?.setString('posts:$id',
        jsonEncode([for (final p in _posts) if (p.authorId == meId) p.toJson()]));
  }

  // ---- comments ---------------------------------------------------------------

  List<Comment> commentsOf(Post p) {
    final list = [...(_comments[p.id] ?? const <Comment>[])];
    list.sort((a, b) => a.at.compareTo(b.at));
    return list;
  }

  int get myCommentCount => _comments.values
      .fold(0, (n, l) => n + l.where((c) => c.authorId == meId).length);

  void addComment(Post p, String text) {
    final t = text.trim();
    if (t.isEmpty) return;
    _comments.putIfAbsent(p.id, () => []).add(Comment(
          id: 'c${DateTime.now().microsecondsSinceEpoch}-${_nextCommentNumber++}',
          postId: p.id,
          authorId: meId,
          text: t,
          at: DateTime.now(),
        ));
    _saveMyComments();
    notifyListeners();
  }

  void deleteComment(Comment c) {
    if (c.authorId != meId) return;
    _comments[c.postId]?.removeWhere((x) => x.id == c.id);
    _saveMyComments();
    notifyListeners();
  }

  void _saveMyComments() {
    final id = _account?.id;
    if (id == null) return;
    _prefs?.setString(
        'comments:$id',
        jsonEncode([
          for (final l in _comments.values)
            for (final c in l)
              if (c.authorId == meId) c.toJson(),
        ]));
  }

  // ---- profile photo -----------------------------------------------------------

  /// Sets (or with null removes) your profile picture. [png] should already be
  /// small, see shrinkImage.
  void setMyPhoto(Uint8List? png) {
    me.photo = png;
    final id = _account?.id;
    if (id != null) {
      if (png == null) {
        _prefs?.remove('photo:$id');
      } else {
        _prefs?.setString('photo:$id', base64Encode(png));
      }
    }
    notifyListeners();
  }

  // ---- rank and leaderboard ----------------------------------------------------

  /// Points from every medal you have unlocked.
  int get achievementPoints =>
      achievements.where((a) => a.unlocked).fold(0, (n, a) => n + a.points);

  RankTier get rank => RankTier.forPoints(achievementPoints);

  /// Rank of any user: yours is computed, demo users use their seed points.
  RankTier rankOf(String userId) => userId == meId
      ? rank
      : RankTier.forPoints(_users[userId]?.seedPoints ?? 0);

  int pointsOf(String userId) =>
      userId == meId ? achievementPoints : (_users[userId]?.seedPoints ?? 0);

  /// Everyone ordered by points, highest first.
  List<AppUser> get leaderboard {
    final all = [me, ..._users.values];
    all.sort((a, b) => pointsOf(b.id).compareTo(pointsOf(a.id)));
    return all;
  }

  /// Medals unlocked since the last call (used for the "unlocked" message).
  List<Achievement> takeNewMedals() {
    if (!isSignedIn) return const [];
    final fresh = [
      for (final a in achievements)
        if (a.unlocked && !_seenMedals.contains(a.title)) a,
    ];
    if (fresh.isEmpty) return const [];
    _seenMedals.addAll([for (final a in fresh) a.title]);
    _saveSeen();
    return fresh;
  }

  void _saveSeen() {
    final id = _account?.id;
    if (id != null) _prefs?.setString('seen:$id', jsonEncode(_seenMedals.toList()));
  }

  // ---- programs and weekly plan --------------------------------------------

  List<Program> get programs => List.unmodifiable(_programs);

  Program get activeProgram =>
      _programs.firstWhere((p) => p.id == _activeProgramId);

  void selectProgram(String id) {
    if (_programs.any((p) => p.id == id)) {
      _activeProgramId = id;
      _programsChanged();
    }
  }

  /// Creates an empty program and makes it the active one.
  void createProgram(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    final p = Program(id: 'prog${_nextProgramNumber++}', name: trimmed);
    _programs.add(p);
    _activeProgramId = p.id;
    _programsChanged();
  }

  void renameProgram(String id, String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    for (final p in _programs) {
      if (p.id == id) p.name = trimmed;
    }
    _programsChanged();
  }

  /// Deletes a program. The last remaining program cannot be deleted.
  void deleteProgram(String id) {
    if (_programs.length <= 1) return;
    _programs.removeWhere((p) => p.id == id);
    if (_activeProgramId == id) _activeProgramId = _programs.first.id;
    _programsChanged();
  }

  /// Copies a template into a new program and makes it the active one.
  void addProgramFromTemplate(ProgramTemplate t, {String? name}) {
    final p = Program(
      id: 'prog${_nextProgramNumber++}',
      name: name ?? t.name,
      description: t.description,
    );
    p.days.clear();
    for (final key in (t.days.keys.toList()..sort())) {
      final day = PlanDay(
          id: '${p.id}-d${_nextDayNumber++}',
          name: 'Day ${p.days.length + 1}',
          type: t.type);
      for (final slug in t.days[key]!) {
        final e = exerciseBySlug(slug);
        if (e != null) {
          day.items.add(PlannedExercise(id: _nextPlannedId++, exercise: e));
        }
      }
      p.days.add(day);
    }
    if (p.days.isEmpty) p.days.add(PlanDay(id: '${p.id}-d1', name: 'Day 1'));
    _programs.add(p);
    _activeProgramId = p.id;
    _programsChanged();
  }

  /// Turns a store plan you own into a program, based on its workout type.
  void addProgramFromPlan(Plan plan) =>
      addProgramFromTemplate(templateForType(plan.type), name: plan.title);

  List<PlannedExercise> planFor(int day) {
    final days = activeProgram.days;
    return day >= 0 && day < days.length
        ? List.unmodifiable(days[day].items)
        : const <PlannedExercise>[];
  }

  PlanDay? _dayAt(int day) {
    final days = activeProgram.days;
    return day >= 0 && day < days.length ? days[day] : null;
  }

  /// Adds a day to the active program and returns its index.
  int addDay() {
    final p = activeProgram;
    p.days.add(PlanDay(id: '${p.id}-d${_nextDayNumber++}', name: 'Day ${p.days.length + 1}'));
    _programsChanged();
    return p.days.length - 1;
  }

  void renameDay(int day, String name) {
    final d = _dayAt(day);
    final trimmed = name.trim();
    if (d == null || trimmed.isEmpty) return;
    d.name = trimmed;
    _programsChanged();
  }

  void setDayType(int day, WorkoutType? type) {
    final d = _dayAt(day);
    if (d == null) return;
    d.type = type;
    _programsChanged();
  }

  /// Removes a day. A program always keeps at least one day.
  void removeDay(int day) {
    final p = activeProgram;
    if (p.days.length <= 1 || _dayAt(day) == null) return;
    p.days.removeAt(day);
    if (p.nextDay >= p.days.length) p.nextDay = 0;
    _programsChanged();
  }

  /// Makes [day] the one to do next (what quick launch opens).
  void setNextDay(int day) {
    if (_dayAt(day) == null) return;
    activeProgram.nextDay = day;
    _programsChanged();
  }

  // ---- pain flags and swaps -------------------------------------------------

  final List<PainFlag> _pain = [];

  /// Sore spots the person flagged. Saved per account.
  List<PainFlag> get painFlags => List.unmodifiable(_pain);
  Set<BodyArea> get painAreas => {for (final f in _pain) f.area};

  void _loadPain(String id) {
    _pain.clear();
    final raw = _prefs?.getString('pain:$id');
    if (raw == null) return;
    try {
      for (final j in jsonDecode(raw) as List<dynamic>) {
        final f = PainFlag.fromJson(j);
        if (f != null) _pain.add(f);
      }
    } on Object {
      _pain.clear();
    }
  }

  void _savePain() {
    final id = _account?.id;
    if (id == null) return;
    _prefs?.setString('pain:$id', jsonEncode([for (final f in _pain) f.toJson()]));
  }

  void setPain(PainFlag f) {
    _pain.removeWhere((x) => x.area == f.area);
    _pain.add(f);
    _savePain();
    notifyListeners();
  }

  void clearPain(BodyArea a) {
    _pain.removeWhere((x) => x.area == a);
    _savePain();
    notifyListeners();
  }

  /// Replaces exercises in [day] as suggested. Reps are kept; weights are
  /// reset to 0 because a different exercise needs a different load.
  /// Returns what to pass to [undoSwaps].
  List<(int, PlannedExercise)> applySwaps(int day, List<Swap> swaps) {
    final d = _dayAt(day);
    final undo = <(int, PlannedExercise)>[];
    if (d == null) return undo;
    for (final s in swaps) {
      final to = s.to;
      if (to == null) continue;
      final i = d.items.indexWhere((p) => p.id == s.itemId);
      if (i < 0) continue;
      final old = d.items[i];
      final fresh = PlannedExercise(id: old.id, exercise: to);
      fresh.sets
        ..clear()
        ..addAll([for (final x in old.sets) SetEntry(reps: x.reps, kg: 0)]);
      d.items[i] = fresh;
      undo.add((i, old));
    }
    _programsChanged();
    return undo;
  }

  void undoSwaps(int day, List<(int, PlannedExercise)> undo) {
    final d = _dayAt(day);
    if (d == null) return;
    for (final (i, old) in undo) {
      if (i < d.items.length) d.items[i] = old;
    }
    _programsChanged();
  }

  void addToPlan(int day, Exercise e) {
    _dayAt(day)?.items.add(PlannedExercise(id: _nextPlannedId++, exercise: e));
    _programsChanged();
  }

  /// Adds a generated workout to a day of the active program.
  void addWodToPlan(int day, Wod wod) {
    final d = _dayAt(day);
    if (d == null) return;
    final withArt = wod.items.map((i) => i.move.slug).whereType<String>();
    d.items.add(PlannedExercise(
      id: _nextPlannedId++,
      exercise: Exercise(
          withArt.isEmpty ? 'burpee' : withArt.first, WorkoutType.crossfit, 'WOD'),
      title: 'WOD: ${wod.title}',
      note: wod.toText(),
    )..open = true);
    _programsChanged();
  }

  /// Adds several exercises as one AMRAP or EMOM block.
  void addBlockToPlan(int day, BlockMode mode, int minutes,
      List<(Exercise, int)> moves) {
    final d = _dayAt(day);
    if (d == null || moves.isEmpty) return;
    d.items.add(PlannedExercise(
      id: _nextPlannedId++,
      exercise: moves.first.$1,
      title: blockTitle(mode, minutes),
      note: blockNote(mode, minutes, [for (final m in moves) (m.$1.name, m.$2)]),
      blockMode: mode.name,
      blockMinutes: minutes,
    )..open = true);
    _programsChanged();
  }

  void removeFromPlan(int day, PlannedExercise p) {
    _dayAt(day)?.items.removeWhere((x) => x.id == p.id);
    _programsChanged();
  }

  void toggleOpen(PlannedExercise p) {
    p.open = !p.open;
    _programsChanged();
  }

  /// Rest between sets during a workout, in seconds. Saved on this device.
  int get restSeconds => _prefs?.getInt('restSeconds') ?? _rest;
  int _rest = 90;

  void setRestSeconds(int seconds) {
    _rest = seconds.clamp(10, 600);
    _prefs?.setInt('restSeconds', _rest);
    notifyListeners();
  }

  void addSet(PlannedExercise p) {
    final last = p.sets.isEmpty ? SetEntry() : p.sets.last;
    p.sets.add(SetEntry(reps: last.reps, kg: last.kg));
    _programsChanged();
  }

  void removeSet(PlannedExercise p, int index) {
    if (p.sets.length <= 1) return;
    p.sets.removeAt(index);
    _programsChanged();
  }

  void adjustReps(SetEntry s, int delta) {
    s.reps = math.max(1, math.min(99, s.reps + delta));
    _programsChanged();
  }

  void adjustKg(SetEntry s, double delta) {
    s.kg = math.max(0.0, s.kg + delta);
    _programsChanged();
  }

  // ---- workout in progress ---------------------------------------------------

  /// The workout in progress, running or paused, or null.
  WorkoutSession? session;

  /// Index of the session's day in the active program, or null when the
  /// session belongs to another program or its day was deleted.
  int? get sessionDayIndex {
    final s = session;
    if (s == null || s.programId != _activeProgramId) return null;
    final i = activeProgram.days.indexWhere((d) => d.id == s.dayId);
    return i < 0 ? null : i;
  }

  /// Begins a workout on a day. It does not notify: it runs while the
  /// workout screen is being built, and the screen reads the session itself.
  WorkoutSession startSession(int dayIndex) {
    final day = _dayAt(dayIndex)!;
    final s = WorkoutSession(programId: activeProgram.id, dayId: day.id);
    session = s;
    saveSession();
    return s;
  }

  /// Writes the session to storage (called as the clock ticks).
  void saveSession() {
    final id = _account?.id;
    if (id == null) return;
    final s = session;
    try {
      if (s == null) {
        _prefs?.remove('wsession:$id');
      } else {
        _prefs?.setString('wsession:$id', jsonEncode(s.toJson()));
      }
    } on Object {
      // Storage full: the workout keeps running in memory.
    }
  }

  void endSession() {
    session = null;
    saveSession();
    notifyListeners();
  }

  void _loadSession(String id) {
    session = null;
    final raw = _prefs?.getString('wsession:$id');
    if (raw == null) return;
    try {
      session = WorkoutSession.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } on Object {
      session = null;
    }
  }

  /// Logs one session for a plan day and moves "next day" forward.
  /// Returns the type logged, or null when the day is empty.
  WorkoutType? completeDay(int day,
      {int? durationSec, List<LoggedExercise> exercises = const []}) {
    final d = _dayAt(day);
    if (d == null || d.items.isEmpty) return null;
    final type = d.effectiveType;
    final p = activeProgram;
    final logId = logWorkout(type,
        title: '${p.name} - ${d.name}',
        durationSec: durationSec,
        exercises: exercises);
    _lastComplete = (logId: logId, programId: p.id, previousNext: p.nextDay);
    if (session?.dayId == d.id) {
      session = null;
      saveSession();
    }
    p.nextDay = (day + 1) % p.days.length;
    _programsChanged();
    return type;
  }

  ({String logId, String programId, int previousNext})? _lastComplete;

  /// Takes back the last [completeDay]: removes its log and restores "up next".
  void undoCompleteDay() {
    final u = _lastComplete;
    if (u == null) return;
    _lastComplete = null;
    removeRecord(u.logId);
    for (final p in _programs) {
      if (p.id == u.programId && u.previousNext < p.days.length) {
        p.nextDay = u.previousNext;
      }
    }
    _programsChanged();
  }

  /// Puts a removed exercise back at [index] (for Undo).
  void restoreToPlan(int day, int index, PlannedExercise p) {
    final d = _dayAt(day);
    if (d == null) return;
    d.items.insert(index.clamp(0, d.items.length), p);
    _programsChanged();
  }

  /// Sessions logged in the previous calendar week (Monday to Sunday),
  /// newest first.
  List<WorkoutLog> get lastWeekLogs {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final thisMonday = today.subtract(Duration(days: today.weekday - 1));
    final lastMonday = thisMonday.subtract(const Duration(days: 7));
    return [
      for (final l in _logs.reversed)
        if (!l.at.isBefore(lastMonday) && l.at.isBefore(thisMonday)) l,
    ];
  }

  void _programsChanged() {
    _savePrograms();
    notifyListeners();
  }

  void _savePrograms() {
    final id = _account?.id;
    if (id == null) return;
    final data = {
      'active': _activeProgramId,
      'nextPlannedId': _nextPlannedId,
      'nextDayNumber': _nextDayNumber,
      'nextProgramNumber': _nextProgramNumber,
      'programs': [
        for (final p in _programs)
          {
            'id': p.id,
            'name': p.name,
            'description': p.description,
            'nextDay': p.nextDay,
            'days': [
              for (final d in p.days)
                {
                  'id': d.id,
                  'name': d.name,
                  'type': d.type?.name,
                  'items': [
                    for (final x in d.items)
                      {
                        'id': x.id,
                        'slug': x.exercise.slug,
                        'type': x.exercise.type.name,
                        'sub': x.exercise.sub,
                        'title': x.title,
                        'note': x.note,
                        if (x.blockMode != null) 'bm': x.blockMode,
                        if (x.blockMode != null) 'bmin': x.blockMinutes,
                        'open': x.open,
                        'sets': [
                          for (final st in x.sets) [st.reps, st.kg],
                        ],
                      },
                  ],
                },
            ],
          },
      ],
    };
    _prefs?.setString('programs:$id', jsonEncode(data));
  }

  /// Restores this account's saved programs. Keeps the starter program when
  /// nothing is saved or the saved data cannot be read.
  void _loadPrograms(String id) {
    final raw = _prefs?.getString('programs:$id');
    if (raw == null) return;
    try {
      final j = jsonDecode(raw) as Map<String, dynamic>;
      final loaded = <Program>[];
      for (final pj in j['programs'] as List<dynamic>) {
        final m = pj as Map<String, dynamic>;
        final days = <PlanDay>[];
        for (final dj in m['days'] as List<dynamic>) {
          final dm = dj as Map<String, dynamic>;
          final t = dm['type'] as String?;
          final day = PlanDay(
            id: dm['id'] as String,
            name: dm['name'] as String,
            type: t == null ? null : WorkoutType.values.byName(t),
          );
          for (final xj in dm['items'] as List<dynamic>) {
            final xm = xj as Map<String, dynamic>;
            final item = PlannedExercise(
              id: xm['id'] as int,
              exercise: Exercise(
                xm['slug'] as String,
                WorkoutType.values.byName(xm['type'] as String),
                xm['sub'] as String,
              ),
              title: xm['title'] as String?,
              note: xm['note'] as String?,
              blockMode: xm['bm'] as String?,
              blockMinutes: (xm['bmin'] as num?)?.toInt() ?? 0,
            )..open = xm['open'] as bool? ?? false;
            item.sets
              ..clear()
              ..addAll([
                for (final sj in xm['sets'] as List<dynamic>)
                  SetEntry(
                    reps: ((sj as List<dynamic>)[0] as num).toInt(),
                    kg: (sj[1] as num).toDouble(),
                  ),
              ]);
            if (item.sets.isEmpty) item.sets.add(SetEntry());
            day.items.add(item);
          }
          days.add(day);
        }
        if (days.isEmpty) continue;
        loaded.add(Program(
          id: m['id'] as String,
          name: m['name'] as String,
          description: m['description'] as String? ?? '',
          days: days,
        )..nextDay = (m['nextDay'] as num?)?.toInt() ?? 0);
      }
      if (loaded.isEmpty) return;
      _programs
        ..clear()
        ..addAll(loaded);
      final active = j['active'] as String? ?? '';
      _activeProgramId =
          loaded.any((p) => p.id == active) ? active : loaded.first.id;
      _nextPlannedId = (j['nextPlannedId'] as num?)?.toInt() ?? _nextPlannedId;
      _nextDayNumber = (j['nextDayNumber'] as num?)?.toInt() ?? _nextDayNumber;
      _nextProgramNumber =
          (j['nextProgramNumber'] as num?)?.toInt() ?? _nextProgramNumber;
    } on Object {
      // Keep the starter program.
    }
  }

  // ---- actions -------------------------------------------------------------

  /// Logs a session and returns its id.
  String logWorkout(WorkoutType type,
      {String? title,
      int? durationSec,
      List<LoggedExercise> exercises = const []}) {
    final now = DateTime.now();
    final logId = 'w${now.microsecondsSinceEpoch}';
    _logs.add(WorkoutLog(type, now,
        id: logId,
        title: title,
        durationSec: durationSec,
        exercises: exercises));
    me.workouts = totalWorkouts;
    _saveLogs();
    notifyListeners();
    return logId;
  }

  // ---- records ---------------------------------------------------------------

  /// Every logged workout, newest first.
  List<WorkoutLog> get records => _logs.reversed.toList();

  /// Adds a finished workout (a recorded or imported run, for example).
  void addRecord(WorkoutLog log) {
    _logs.add(log);
    _logs.sort((a, b) => a.at.compareTo(b.at));
    me.workouts = totalWorkouts;
    _saveLogs();
    notifyListeners();
  }

  /// Removes a workout and returns it so the caller can offer Undo.
  WorkoutLog? removeRecord(String id) {
    final i = _logs.indexWhere((l) => l.id == id);
    if (i < 0) return null;
    final removed = _logs.removeAt(i);
    me.workouts = totalWorkouts;
    _saveLogs();
    notifyListeners();
    return removed;
  }

  void _saveLogs() {
    final id = _account?.id;
    if (id == null) return;
    _prefs?.setString(
        'logs:$id', jsonEncode([for (final l in _logs) l.toJson()]));
  }

  void toggleFollow(String userId) {
    final user = _users[userId];
    if (user == null) return;
    if (_following.remove(userId)) {
      user.followers -= 1;
    } else {
      _following.add(userId);
      user.followers += 1;
    }
    notifyListeners();
  }

  /// Prototype purchase: no money moves. See docs/BACKEND.md for payments.
  void buyPlan(Plan plan) {
    if (owns(plan)) return;
    _purchasedPlanIds.add(plan.id);
    notifyListeners();
  }

  void publishPlan({
    required String title,
    required String description,
    required WorkoutType type,
    required int weeks,
    required double priceUsd,
    Uint8List? image,
  }) {
    _plans.insert(
      0,
      Plan(
        id: 'p${_nextPlanNumber++}',
        title: title,
        description: description,
        type: type,
        weeks: weeks,
        priceUsd: priceUsd,
        sellerId: meId,
        image: image,
      ),
    );
    notifyListeners();
  }

  void sendMessage(String toUserId, String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    final list = _chats.putIfAbsent(toUserId, () => []);
    list.add(ChatMessage(fromId: meId, text: trimmed, sentAt: DateTime.now()));
    notifyListeners();
  }

  // ---- seed data -----------------------------------------------------------

  void _seed() {
    me = AppUser(
      id: meId,
      name: 'You',
      handle: 'you',
      bio: 'Add a bio',
      city: '',
    );

    final starter = Program(id: 'prog1', name: 'My Program');
    _programs.add(starter);
    _activeProgramId = starter.id;
    _myFollowers.addAll(const ['u1', 'u3']);
    me.followers = _myFollowers.length;

    void addUser(AppUser u) => _users[u.id] = u;
    addUser(AppUser(
      id: 'u1',
      name: 'Lana Ahmed',
      handle: 'lana.lifts',
      bio: 'Powerlifting coach. Strength plans that stick.',
      city: 'Erbil',
      followers: 1240,
      workouts: 312,
      seedPoints: 410,
    ));
    addUser(AppUser(
      id: 'u2',
      name: 'Karwan Omar',
      handle: 'karwan.runs',
      bio: 'Marathon runner. 5K to half marathon plans.',
      city: 'Sulaimaniyah',
      followers: 860,
      workouts: 540,
      seedPoints: 520,
    ));
    addUser(AppUser(
      id: 'u3',
      name: 'Dilan Salih',
      handle: 'dilan.flow',
      bio: 'Pilates instructor and mobility nerd.',
      city: 'Duhok',
      followers: 2100,
      workouts: 275,
      seedPoints: 250,
    ));
    addUser(AppUser(
      id: 'u4',
      name: 'Hawre Jaza',
      handle: 'hawre.wod',
      bio: 'CrossFit coach. Daily WODs.',
      city: 'Kirkuk',
      followers: 530,
      workouts: 410,
      seedPoints: 330,
    ));

    _plans.addAll(const [
      Plan(
        id: 'p1',
        title: '12-Week Strength Base',
        description:
            'Three full-body days a week built on squat, bench and deadlift.',
        type: WorkoutType.gym,
        weeks: 12,
        priceUsd: 14.99,
        sellerId: 'u1',
      ),
      Plan(
        id: 'p2',
        title: 'Couch to 10K',
        description: 'Walk-run intervals that build to a continuous 10K.',
        type: WorkoutType.running,
        weeks: 10,
        priceUsd: 9.99,
        sellerId: 'u2',
      ),
      Plan(
        id: 'p3',
        title: 'Core and Posture',
        description: 'Twenty-minute Pilates sessions for a stronger core.',
        type: WorkoutType.pilates,
        weeks: 6,
        priceUsd: 0,
        sellerId: 'u3',
      ),
      Plan(
        id: 'p4',
        title: 'Engine Builder WODs',
        description: 'Short, hard CrossFit workouts for conditioning.',
        type: WorkoutType.crossfit,
        weeks: 8,
        priceUsd: 12.50,
        sellerId: 'u4',
      ),
      Plan(
        id: 'p5',
        title: 'Weekly Recovery Reset',
        description: 'Mobility and stretching routine for rest days.',
        type: WorkoutType.recovery,
        weeks: 4,
        priceUsd: 0,
        sellerId: 'u3',
      ),
    ]);

    final now = DateTime.now();
    _posts.addAll([
      Post(
        id: 'post1',
        authorId: 'u1',
        text: 'New deadlift PR after 12 weeks on the base plan.',
        createdAt: now.subtract(const Duration(hours: 2)),
        attachment: const PostAttachment(
          kind: AttachmentKind.pr,
          title: 'Deadlift',
          detail: '180 kg x 1',
        ),
        baseLikes: 48,
      ),
      Post(
        id: 'post2',
        authorId: 'u3',
        text: 'My free core plan is live. Twenty minutes, no equipment.',
        createdAt: now.subtract(const Duration(hours: 5)),
        attachment: const PostAttachment(
          kind: AttachmentKind.plan,
          title: 'Core and Posture',
          detail: '6 weeks - Free',
        ),
        baseLikes: 91,
      ),
      Post(
        id: 'post3',
        authorId: 'u2',
        text: 'Sunday long run done. Easy pace, tired legs.',
        createdAt: now.subtract(const Duration(days: 1)),
        baseLikes: 27,
      ),
      Post(
        id: 'post4',
        authorId: 'u4',
        text: 'Fran today. Thrusters and pull-ups, nothing else.',
        createdAt: now.subtract(const Duration(days: 2)),
        attachment: const PostAttachment(
          kind: AttachmentKind.pr,
          title: 'Fran',
          detail: '4:52',
        ),
        baseLikes: 63,
      ),
    ]);

    _comments['post1'] = [
      Comment(
        id: 'sc1',
        postId: 'post1',
        authorId: 'u4',
        text: 'Huge. What was your top set before?',
        at: now.subtract(const Duration(hours: 1, minutes: 30)),
      ),
    ];
    _comments['post3'] = [
      Comment(
        id: 'sc2',
        postId: 'post3',
        authorId: 'u1',
        text: 'Easy pace is where the gains are.',
        at: now.subtract(const Duration(hours: 20)),
      ),
    ];

    _chats['u1'] = [
      ChatMessage(
        fromId: 'u1',
        text: 'Hey! Thanks for following. Questions about the plan?',
        sentAt: now.subtract(const Duration(hours: 3)),
      ),
    ];
  }
}

/// Makes [AppState] available to the widget tree.
class AppScope extends InheritedNotifier<AppState> {
  const AppScope({
    super.key,
    required AppState state,
    required super.child,
  }) : super(notifier: state);

  static AppState of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope missing above this widget');
    return scope!.notifier!;
  }
}
