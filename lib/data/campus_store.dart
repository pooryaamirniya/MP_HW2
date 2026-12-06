import 'dart:convert';

import 'package:flutter/material.dart';

import 'local_storage.dart';
import 'models.dart';
import 'term_1405.dart';

int _idSequence = 0;
String newId() => '${DateTime.now().microsecondsSinceEpoch}-${_idSequence++}';

/// Single local source of truth shared by all screens.
/// UI mutations call [save], which notifies synchronously and queues disk writes.
class CampusStore extends ChangeNotifier {
  final LocalStorage _storage;
  Future<void> _writeQueue = Future.value();
  List<Course> courses = [];
  List<Assignment> assignments = [];
  List<Project> projects = [];
  List<Exam> exams = [];
  List<CampusEvent> events = [];
  List<Semester> semesters = [];
  static const _studentName = 'پوریا امیرنیا';
  String profileName = _studentName;
  final String studentId = '401170518';
  String major = designMajor;
  double? gpa = designGpa;
  ThemeMode themeMode = ThemeMode.light;
  bool onboarded = false, pinEnabled = false, biometricEnabled = false;
  bool deviceRemindersEnabled = false;
  int reminderMinutes = 60;
  String pin = '', language = 'fa';
  String? lastError;

  CampusStore({LocalStorage? storage})
    : _storage = storage ?? createLocalStorage() {
    _seed();
  }

  Semester? get activeSemester {
    for (final semester in semesters) {
      if (!semester.archived) return semester;
    }
    return null;
  }

  List<Course> get activeCourses =>
      courses.where((c) => c.semesterId == activeSemester?.id).toList();

  Future<void> load() async {
    try {
      final raw = await _storage.read();
      if (raw != null) {
        _apply(_decode(raw));
        if (_upgradeInitialTerm()) await save();
      } else {
        await save();
      }
      lastError = null;
    } catch (error) {
      // Keep the existing file intact so a bad read never destroys a backup.
      lastError = 'خواندن اطلاعات محلی ناموفق بود: $error';
    }
    notifyListeners();
  }

  Future<void> save() {
    notifyListeners();
    final snapshot = exportJson();
    final operation = _writeQueue.catchError((_) {}).then((_) async {
      try {
        await _storage.write(snapshot);
        lastError = null;
      } catch (error) {
        lastError = 'ذخیره اطلاعات محلی ناموفق بود: $error';
        rethrow;
      }
    });
    _writeQueue = operation;
    return operation;
  }

  String exportJson() => const JsonEncoder.withIndent('  ').convert({
    'app': 'CampusLife',
    'version': 1,
    'exportedAt': DateTime.now().toUtc().toIso8601String(),
    'profile': {
      'name': profileName,
      'studentId': studentId,
      'major': major,
      'gpa': gpa,
    },
    'settings': {
      'theme': themeMode.name,
      'language': language,
      'onboarded': onboarded,
      'pinEnabled': pinEnabled,
      'biometricEnabled': biometricEnabled,
      'deviceRemindersEnabled': deviceRemindersEnabled,
      'reminderMinutes': reminderMinutes,
      'pin': pin,
    },
    'semesters': semesters.map((s) => s.toJson()).toList(),
    'courses': courses.map((s) => s.toJson()).toList(),
    'assignments': assignments.map((s) => s.toJson()).toList(),
    'projects': projects.map((s) => s.toJson()).toList(),
    'exams': exams.map((s) => s.toJson()).toList(),
    'events': events.map((s) => s.toJson()).toList(),
  });

  Future<void> importJson(String raw) async {
    // Parse and validate the entire object before touching live data or storage.
    final decoded = _decode(raw);
    final previous = _decode(exportJson());
    _apply(decoded);
    _upgradeInitialTerm();
    // Permission and biometric enrollment belong to this device.
    deviceRemindersEnabled = previous.deviceRemindersEnabled;
    biometricEnabled = false;
    try {
      await save();
    } catch (_) {
      _apply(previous);
      notifyListeners();
      rethrow;
    }
  }

  Future<void> reset() async {
    _seed();
    profileName = _studentName;
    major = designMajor;
    gpa = designGpa;
    themeMode = ThemeMode.light;
    onboarded = false;
    pinEnabled = false;
    biometricEnabled = false;
    deviceRemindersEnabled = false;
    reminderMinutes = 60;
    pin = '';
    language = 'fa';
    await save();
  }

  _Snapshot _decode(String raw) {
    if (raw.length > 10 * 1024 * 1024) {
      throw const FormatException('فایل پشتیبان بیش از حد بزرگ است');
    }
    final value = jsonDecode(raw);
    if (value is! Map<String, dynamic> ||
        value['app'] != 'CampusLife' ||
        value['version'] != 1) {
      throw const FormatException('ساختار یا نسخه فایل پشتیبان معتبر نیست');
    }
    final snapshot = _Snapshot(value);
    snapshot.validate();
    return snapshot;
  }

  void _apply(_Snapshot snapshot) {
    courses = snapshot.courses;
    assignments = snapshot.assignments;
    projects = snapshot.projects;
    exams = snapshot.exams;
    events = snapshot.events;
    semesters = snapshot.semesters;
    profileName = snapshot.profileName;
    major = snapshot.major;
    gpa = snapshot.gpa;
    themeMode = snapshot.themeMode;
    onboarded = snapshot.onboarded;
    pinEnabled = snapshot.pinEnabled;
    biometricEnabled = snapshot.biometricEnabled;
    deviceRemindersEnabled = snapshot.deviceRemindersEnabled;
    reminderMinutes = snapshot.reminderMinutes;
    pin = snapshot.pin;
    language = snapshot.language;
  }

  void _seed() {
    courses = initialCourses();
    semesters = initialSemesters(courses);
    assignments = initialAssignments();
    exams = initialExams();
    projects = initialProjects();
    events = [];
  }

  bool _upgradeInitialTerm() {
    final previous = activeSemester;
    if (previous == null ||
        !const {'fall-1405', 'fall-1405-registered'}.contains(previous.id) ||
        semesters.any((semester) => semester.id == initialTermId)) {
      return false;
    }

    // Archive the earlier dataset with its original IDs and all local edits.
    previous
      ..title = '${previous.title} (نسخهٔ قبلی)'
      ..archived = true
      ..credits = courses
          .where((course) => course.semesterId == previous.id)
          .fold(0, (total, course) => total + course.credits);
    final designCourses = initialCourses();
    final existingSemesterIds = semesters
        .map((semester) => semester.id)
        .toSet();
    semesters.addAll(
      initialSemesters(designCourses)
          .where((semester) => !existingSemesterIds.contains(semester.id)),
    );
    courses.addAll(designCourses);
    assignments.addAll(initialAssignments());
    exams.addAll(initialExams());
    projects.addAll(initialProjects());

    if (profileName == 'حسین احمدی') {
      profileName = _studentName;
    }
    if (profileName == _studentName) {
      if (major.isEmpty) major = designMajor;
      gpa ??= designGpa;
    }
    return true;
  }
}

class _Snapshot {
  late final List<Course> courses;
  late final List<Assignment> assignments;
  late final List<Project> projects;
  late final List<Exam> exams;
  late final List<CampusEvent> events;
  late final List<Semester> semesters;
  late final String profileName, major, pin, language;
  late final double? gpa;
  late final ThemeMode themeMode;
  late final bool onboarded, pinEnabled, biometricEnabled;
  late final bool deviceRemindersEnabled;
  late final int reminderMinutes;

  _Snapshot(Map<String, dynamic> json) {
    List<T> read<T>(String key, T Function(Json) factory) {
      final array = json[key];
      if (array is! List || array.length > 20000) {
        throw FormatException('Invalid $key');
      }
      return array.map((item) {
        if (item is! Map<String, dynamic>) {
          throw FormatException('Invalid $key item');
        }
        return factory(item);
      }).toList();
    }

    courses = read('courses', Course.fromJson);
    assignments = read('assignments', Assignment.fromJson);
    projects = read('projects', Project.fromJson);
    exams = read('exams', Exam.fromJson);
    events = read('events', CampusEvent.fromJson);
    semesters = read('semesters', Semester.fromJson);
    final profile = json['profile'];
    final settings = json['settings'];
    if (profile is! Map<String, dynamic> || settings is! Map<String, dynamic>) {
      throw const FormatException('Missing profile or settings');
    }
    profileName = _string(profile, 'name');
    major = _string(profile, 'major');
    final grade = profile['gpa'];
    if (!profile.containsKey('gpa') ||
        (grade != null &&
            (grade is! num || !grade.isFinite || grade < 0 || grade > 20))) {
      throw const FormatException('Invalid GPA');
    }
    gpa = (grade as num?)?.toDouble();
    language = _string(settings, 'language');
    if (!['fa', 'en'].contains(language)) {
      throw const FormatException('Invalid language');
    }
    final theme = _string(settings, 'theme');
    themeMode = ThemeMode.values.firstWhere(
      (v) => v.name == theme,
      orElse: () => throw const FormatException('Invalid theme'),
    );
    pin = _string(settings, 'pin');
    onboarded = _bool(settings, 'onboarded');
    pinEnabled = _bool(settings, 'pinEnabled');
    biometricEnabled = _bool(settings, 'biometricEnabled');
    final lead = settings['reminderMinutes'] ?? 60;
    if (lead is! int || ![0, 15, 30, 60, 1440].contains(lead)) {
      throw const FormatException('Invalid reminder lead time');
    }
    reminderMinutes = lead;
    deviceRemindersEnabled =
        settings.containsKey('deviceRemindersEnabled') &&
        _bool(settings, 'deviceRemindersEnabled');
    if (pinEnabled && !RegExp(r'^\d{4}$').hasMatch(pin)) {
      throw const FormatException('Invalid PIN');
    }
  }

  static String _string(Json j, String key) {
    final v = j[key];
    if (v is! String || v.length > 100000) {
      throw FormatException('Invalid $key');
    }
    return v;
  }

  static bool _bool(Json j, String key) {
    final v = j[key];
    if (v is! bool) throw FormatException('Invalid $key');
    return v;
  }

  void validate() {
    Set<String> ids(Iterable<String> values) {
      final array = values.toList();
      final set = array.toSet();
      if (set.length != array.length || set.contains('')) {
        throw const FormatException('Duplicate or missing identifiers');
      }
      return set;
    }

    final semesterIds = ids(semesters.map((v) => v.id));
    final courseIds = ids(courses.map((v) => v.id));
    ids(assignments.map((v) => v.id));
    ids(projects.map((v) => v.id));
    ids(exams.map((v) => v.id));
    ids(events.map((v) => v.id));
    if (semesters.where((s) => !s.archived).length > 1) {
      throw const FormatException('Multiple active semesters');
    }
    for (final semester in semesters) {
      if (semester.title.trim().isEmpty ||
          semester.end.isBefore(semester.start) ||
          semester.credits < 0 ||
          (semester.gpa != null && (semester.gpa! < 0 || semester.gpa! > 20))) {
        throw const FormatException('Invalid semester');
      }
    }
    for (final course in courses) {
      if (!semesterIds.contains(course.semesterId) ||
          course.title.trim().isEmpty ||
          course.credits < 0 ||
          course.credits > 6 ||
          course.colorValue < 0 ||
          course.colorValue > 0xFFFFFFFF) {
        throw const FormatException('Invalid course');
      }
      ids(course.sessions.map((s) => s.id));
      for (final session in course.sessions) {
        int minutes(String v) {
          if (!RegExp(r'^(?:[01]\d|2[0-3]):[0-5]\d$').hasMatch(v)) {
            throw const FormatException('Invalid session time');
          }
          final parts = v.split(':').map(int.parse).toList();
          return parts[0] * 60 + parts[1];
        }

        if (session.day < 0 ||
            session.day > 6 ||
            minutes(session.start) >= minutes(session.end)) {
          throw const FormatException('Invalid session');
        }
      }
    }
    for (final assignment in assignments) {
      if (!courseIds.contains(assignment.courseId) ||
          assignment.title.trim().isEmpty ||
          (assignment.extendedDeadline?.isBefore(assignment.deadline) ??
              false)) {
        throw const FormatException('Invalid assignment');
      }
      ids(assignment.checklist.map((t) => t.id));
    }
    for (final project in projects) {
      if (!courseIds.contains(project.courseId) ||
          project.title.trim().isEmpty) {
        throw const FormatException('Invalid project');
      }
      ids(project.phases.map((p) => p.id));
      for (final phase in project.phases) {
        ids(phase.tasks.map((t) => t.id));
      }
    }
    for (final exam in exams) {
      if (!courseIds.contains(exam.courseId) ||
          exam.title.trim().isEmpty ||
          exam.preparation < 0 ||
          exam.preparation > 1) {
        throw const FormatException('Invalid exam');
      }
    }
    if (events.any((e) => e.title.trim().isEmpty)) {
      throw const FormatException('Invalid event');
    }
  }
}
