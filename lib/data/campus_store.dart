import 'dart:convert';

import 'package:flutter/material.dart';

import 'local_storage.dart';
import 'models.dart';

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
  String profileName = 'حسین احمدی';
  final String studentId = '401170518';
  String major = 'مهندسی کامپیوتر';
  double gpa = 18.45;
  ThemeMode themeMode = ThemeMode.light;
  bool onboarded = false, pinEnabled = false, biometricEnabled = false;
  bool deviceRemindersEnabled = false;
  int reminderMinutes = 60;
  String pin = '', language = 'fa';
  String? lastError;

  CampusStore({LocalStorage? storage, DateTime? now})
    : _storage = storage ?? createLocalStorage() {
    _seed(now ?? DateTime.now());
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
    _seed(DateTime.now());
    profileName = 'حسین احمدی';
    major = 'مهندسی کامپیوتر';
    gpa = 18.45;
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

  void _seed(DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    DateTime due(int offset, [int hour = 23, int minute = 59]) =>
        today.add(Duration(days: offset, hours: hour, minutes: minute));
    semesters = [
      Semester(
        id: 'fall-1405',
        title: 'نیم‌سال اول ۱۴۰۵',
        start: DateTime(2026, 9, 23),
        end: DateTime(2027, 1, 20),
        credits: 18,
      ),
      Semester(
        id: 'spring-1404',
        title: 'نیم‌سال دوم ۱۴۰۴',
        start: DateTime(2026, 2, 1),
        end: DateTime(2026, 6, 30),
        archived: true,
        gpa: 18.2,
        credits: 20,
      ),
      Semester(
        id: 'fall-1404',
        title: 'نیم‌سال اول ۱۴۰۴',
        start: DateTime(2025, 9, 23),
        end: DateTime(2026, 1, 20),
        archived: true,
        gpa: 17.9,
        credits: 17,
      ),
    ];
    ClassSession session(
      String id,
      int day,
      String start,
      String end,
      String room,
    ) => ClassSession(id: id, day: day, start: start, end: end, room: room);
    courses = [
      Course(
        id: 'ds',
        semesterId: 'fall-1405',
        title: 'ساختمان داده‌ها',
        code: 'CE204',
        instructor: 'دکتر محمدی',
        room: 'کلاس ۱۰۲',
        credits: 3,
        colorValue: 0xFF2563EB,
        sessions: [
          session('ds-sat', 0, '08:00', '10:00', 'کلاس ۱۰۲'),
          session('ds-mon', 2, '08:00', '10:00', 'کلاس ۱۰۲'),
        ],
      ),
      Course(
        id: 'os',
        semesterId: 'fall-1405',
        title: 'سیستم‌های عامل',
        code: 'CE340',
        instructor: 'دکتر حسینی',
        room: 'کلاس ۲۰۴',
        credits: 3,
        colorValue: 0xFF0D9488,
        sessions: [
          session('os-mon', 2, '13:30', '15:30', 'کلاس ۲۰۴'),
          session('os-wed', 4, '13:30', '15:30', 'کلاس ۲۰۴'),
        ],
      ),
      Course(
        id: 'db',
        semesterId: 'fall-1405',
        title: 'پایگاه داده‌ها',
        code: 'CE384',
        instructor: 'دکتر کریمی',
        room: 'کلاس ۳۰۱',
        credits: 4,
        colorValue: 0xFF7C3AED,
        sessions: [
          session('db-sun', 1, '10:00', '12:00', 'کلاس ۳۰۱'),
          session('db-tue', 3, '10:00', '12:00', 'کلاس ۳۰۱'),
        ],
      ),
      Course(
        id: 'net',
        semesterId: 'fall-1405',
        title: 'شبکه‌های کامپیوتری',
        code: 'CE443',
        instructor: 'مهندس اکبری',
        room: 'آزمایشگاه شبکه',
        credits: 4,
        colorValue: 0xFFF59E0B,
        sessions: [session('net-tue', 3, '14:00', '16:00', 'آزمایشگاه شبکه')],
      ),
      Course(
        id: 'mobile',
        semesterId: 'fall-1405',
        title: 'برنامه‌سازی موبایل',
        code: 'CE408',
        instructor: 'دکتر رضایی',
        room: 'کلاس ۲۰۱',
        credits: 4,
        colorValue: 0xFFEC4899,
        sessions: [
          session('mobile-sat', 0, '10:30', '12:30', 'کلاس ۲۰۱'),
          session('mobile-wed', 4, '10:30', '12:30', 'کلاس ۲۰۱'),
        ],
      ),
    ];
    assignments = [
      Assignment(
        id: 'avl',
        courseId: 'ds',
        title: 'تمرین ۳: درخت جستجو و AVL',
        description: 'پیاده‌سازی درخت جستجوی دودویی، پیمایش درخت و چرخش‌های متعادل‌سازی AVL.',
        deadline: due(0),
        extendedDeadline: due(3),
        extensionReason: 'تمدید اعلام‌شده توسط استاد',
        checklist: [
          TaskItem(id: 'avl-1', title: 'سوال ۱: درج و حذف در BST', done: true),
          TaskItem(id: 'avl-2', title: 'سوال ۲: پیمایش درخت', done: true),
          TaskItem(id: 'avl-3', title: 'سوال ۳: چرخش‌های AVL'),
        ],
      ),
      Assignment(
        id: 'threads',
        courseId: 'os',
        title: 'تمرین ۲: هم‌روندی و نخ‌ها',
        deadline: due(5),
        description: 'حل مسائل همگام‌سازی و پیاده‌سازی قفل و سمافور.',
        checklist: [
          TaskItem(id: 'thread-1', title: 'پیاده‌سازی تولیدکننده و مصرف‌کننده'),
          TaskItem(id: 'thread-2', title: 'تحلیل بن‌بست'),
        ],
      ),
      Assignment(
        id: 'flutter-ui',
        courseId: 'mobile',
        title: 'تمرین ۲: رابط کاربری CampusLife',
        deadline: due(13),
        description: 'پیاده‌سازی صفحات اپلیکیشن مطابق طراحی Figcraft.',
        checklist: [
          TaskItem(
            id: 'ui-1',
            title: 'صفحات اصلی و مسیرهای پیمایش',
            done: true,
          ),
          TaskItem(id: 'ui-2', title: 'فرم‌ها و ذخیره‌سازی محلی'),
          TaskItem(id: 'ui-3', title: 'آزمایش و خروجی APK'),
        ],
      ),
    ];
    projects = [
      Project(
        id: 'db-project',
        courseId: 'db',
        title: 'پروژه مدیریت کتابخانه',
        description: 'طراحی و پیاده‌سازی پایگاه داده یک کتابخانه دانشگاهی.',
        phases: [
          ProjectPhase(
            id: 'db-phase1',
            title: 'فاز ۱: تحلیل و مدل‌سازی',
            deadline: due(-5),
            completed: true,
            tasks: [
              TaskItem(id: 'db-task1', title: 'طراحی نمودار ER', done: true),
              TaskItem(id: 'db-task2', title: 'تعریف موجودیت‌ها', done: true),
            ],
          ),
          ProjectPhase(
            id: 'db-phase2',
            title: 'فاز ۲: پیاده‌سازی',
            deadline: due(7),
            tasks: [
              TaskItem(id: 'db-task3', title: 'ساخت جدول‌ها', done: true),
              TaskItem(id: 'db-task4', title: 'نوشتن پرس‌وجوها'),
              TaskItem(id: 'db-task5', title: 'آزمون پایگاه داده'),
            ],
          ),
        ],
      ),
      Project(
        id: 'ds-project',
        courseId: 'ds',
        title: 'پروژه موتور جستجوی کوچک',
        description: 'ساخت نمایه و جستجوی سریع با ساختمان داده مناسب.',
        phases: [
          ProjectPhase(
            id: 'ds-phase1',
            title: 'فاز ۱: معماری پایه',
            deadline: due(10),
            tasks: [
              TaskItem(id: 'ds-task1', title: 'انتخاب ساختمان داده'),
              TaskItem(id: 'ds-task2', title: 'طراحی واسط جستجو'),
            ],
          ),
        ],
      ),
    ];
    exams = [
      Exam(
        id: 'os-mid',
        courseId: 'os',
        title: 'میان‌ترم سیستم‌های عامل',
        type: 'میان‌ترم',
        date: due(5, 9, 0),
        room: 'تالار ۲',
        seat: '۲۴',
        topics: 'فرایندها، زمان‌بندی، هم‌روندی و مدیریت حافظه',
        preparation: .4,
      ),
      Exam(
        id: 'ds-quiz',
        courseId: 'ds',
        title: 'کوییز درخت‌ها',
        type: 'کوییز',
        date: due(2, 8, 0),
        room: 'کلاس ۱۰۲',
        topics: 'درخت جستجو و AVL',
        preparation: .65,
      ),
      Exam(
        id: 'net-final',
        courseId: 'net',
        title: 'پایان‌ترم شبکه‌های کامپیوتری',
        type: 'پایان‌ترم',
        date: due(45, 14, 0),
        room: 'تالار ۱',
        topics: 'لایه‌های شبکه، مسیریابی و پروتکل TCP',
      ),
    ];
    events = [
      CampusEvent(
        id: 'workshop',
        title: 'کارگاه Flutter',
        category: 'کارگاه',
        date: due(1, 16, 0),
        location: 'سالن جابر',
        description:
            'کارگاه کاربردی طراحی رابط کاربری با Flutter، انجمن علمی دانشکده.',
        reminder: true,
      ),
      CampusEvent(
        id: 'study',
        title: 'جلسه گروهی پروژه پایگاه داده',
        category: 'علمی',
        date: due(3, 12, 30),
        location: 'کتابخانه مرکزی',
        reminder: true,
      ),
    ];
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
  late final double gpa;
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
    if (grade is! num || !grade.isFinite || grade < 0 || grade > 20) {
      throw const FormatException('Invalid GPA');
    }
    gpa = grade.toDouble();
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
          course.credits < 1 ||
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
