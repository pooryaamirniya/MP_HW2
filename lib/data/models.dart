/// Local domain models. Dates are stored as ISO-8601 strings in versioned JSON.
library;

typedef Json = Map<String, dynamic>;

String _text(Json j, String key, [String fallback = '']) {
  final value = j[key];
  if (value == null) return fallback;
  if (value is! String) throw FormatException('Invalid $key');
  return value;
}

int _integer(Json j, String key, [int fallback = 0]) {
  final value = j[key];
  if (value == null) return fallback;
  if (value is! int) throw FormatException('Invalid $key');
  return value;
}

double _number(Json j, String key, [double fallback = 0]) {
  final value = j[key];
  if (value == null) return fallback;
  if (value is! num || !value.isFinite) throw FormatException('Invalid $key');
  return value.toDouble();
}

bool _flag(Json j, String key, [bool fallback = false]) {
  final value = j[key];
  if (value == null) return fallback;
  if (value is! bool) throw FormatException('Invalid $key');
  return value;
}

DateTime _date(Json j, String key) {
  final value = j[key];
  if (value is! String) throw FormatException('Missing date: $key');
  return DateTime.parse(value);
}

List<T> _items<T>(Json j, String key, T Function(Json) factory) {
  final value = j[key] ?? <dynamic>[];
  if (value is! List) throw FormatException('Invalid $key');
  return value.map((v) {
    if (v is! Map<String, dynamic>) throw FormatException('Invalid $key item');
    return factory(v);
  }).toList();
}

class ClassSession {
  String id;

  /// Saturday=0 through Friday=6.
  int day;
  String start, end, room;
  ClassSession({
    required this.id,
    required this.day,
    required this.start,
    required this.end,
    this.room = '',
  });
  Json toJson() => {
    'id': id,
    'day': day,
    'start': start,
    'end': end,
    'room': room,
  };
  factory ClassSession.fromJson(Json j) => ClassSession(
    id: _text(j, 'id'),
    day: _integer(j, 'day'),
    start: _text(j, 'start'),
    end: _text(j, 'end'),
    room: _text(j, 'room'),
  );
}

class Course {
  String id, semesterId, title, code, instructor, group, room;
  int credits, colorValue;
  List<ClassSession> sessions;
  Course({
    required this.id,
    required this.semesterId,
    required this.title,
    this.code = '',
    this.instructor = '',
    this.group = '',
    this.room = '',
    this.credits = 3,
    this.colorValue = 0xFF2563EB,
    List<ClassSession>? sessions,
  }) : sessions = sessions ?? [];
  Json toJson() => {
    'id': id,
    'semesterId': semesterId,
    'title': title,
    'code': code,
    'instructor': instructor,
    'group': group,
    'room': room,
    'credits': credits,
    'colorValue': colorValue,
    'sessions': sessions.map((v) => v.toJson()).toList(),
  };
  factory Course.fromJson(Json j) => Course(
    id: _text(j, 'id'),
    semesterId: _text(j, 'semesterId'),
    title: _text(j, 'title'),
    code: _text(j, 'code'),
    instructor: _text(j, 'instructor'),
    group: _text(j, 'group'),
    room: _text(j, 'room'),
    credits: _integer(j, 'credits', 3),
    colorValue: _integer(j, 'colorValue', 0xFF2563EB),
    sessions: _items(j, 'sessions', ClassSession.fromJson),
  );
}

class TaskItem {
  String id, title;
  bool done;
  TaskItem({required this.id, required this.title, this.done = false});
  Json toJson() => {'id': id, 'title': title, 'done': done};
  factory TaskItem.fromJson(Json j) => TaskItem(
    id: _text(j, 'id'),
    title: _text(j, 'title'),
    done: _flag(j, 'done'),
  );
}

class Assignment {
  String id, courseId, title, description, extensionReason;
  DateTime deadline;
  DateTime? assignedAt;
  DateTime? extendedDeadline;
  bool completed;
  List<TaskItem> checklist;
  Assignment({
    required this.id,
    required this.courseId,
    required this.title,
    required this.deadline,
    this.assignedAt,
    this.description = '',
    this.extendedDeadline,
    this.extensionReason = '',
    this.completed = false,
    List<TaskItem>? checklist,
  }) : checklist = checklist ?? [];
  DateTime get effectiveDeadline => extendedDeadline ?? deadline;
  double get progress => completed
      ? 1
      : checklist.isEmpty
      ? 0
      : checklist.where((i) => i.done).length / checklist.length;
  String get status => statusAt(DateTime.now());
  String statusAt(DateTime now) {
    if (completed) return 'انجام‌شده';
    if (now.isAfter(effectiveDeadline)) return 'عقب‌افتاده';
    if (extendedDeadline != null) return 'تمدیدشده';
    if (checklist.any((i) => i.done)) return 'در حال انجام';
    return 'شروع‌نشده';
  }

  Json toJson() => {
    'id': id,
    'courseId': courseId,
    'title': title,
    'description': description,
    'deadline': deadline.toIso8601String(),
    'assignedAt': assignedAt?.toIso8601String(),
    'extendedDeadline': extendedDeadline?.toIso8601String(),
    'extensionReason': extensionReason,
    'completed': completed,
    'checklist': checklist.map((v) => v.toJson()).toList(),
  };
  factory Assignment.fromJson(Json j) => Assignment(
    id: _text(j, 'id'),
    courseId: _text(j, 'courseId'),
    title: _text(j, 'title'),
    description: _text(j, 'description'),
    deadline: _date(j, 'deadline'),
    assignedAt: j['assignedAt'] == null ? null : _date(j, 'assignedAt'),
    extendedDeadline: j['extendedDeadline'] == null
        ? null
        : _date(j, 'extendedDeadline'),
    extensionReason: _text(j, 'extensionReason'),
    completed: _flag(j, 'completed'),
    checklist: _items(j, 'checklist', TaskItem.fromJson),
  );
}

class ProjectPhase {
  String id, title, description;
  DateTime deadline;
  List<TaskItem> tasks;
  bool completed;
  ProjectPhase({
    required this.id,
    required this.title,
    required this.deadline,
    this.description = '',
    this.completed = false,
    List<TaskItem>? tasks,
  }) : tasks = tasks ?? [];
  double get progress => completed
      ? 1
      : tasks.isEmpty
      ? 0
      : tasks.where((i) => i.done).length / tasks.length;
  Json toJson() => {
    'id': id,
    'title': title,
    'deadline': deadline.toIso8601String(),
    'description': description,
    'completed': completed,
    'tasks': tasks.map((v) => v.toJson()).toList(),
  };
  factory ProjectPhase.fromJson(Json j) => ProjectPhase(
    id: _text(j, 'id'),
    title: _text(j, 'title'),
    deadline: _date(j, 'deadline'),
    description: _text(j, 'description'),
    completed: _flag(j, 'completed'),
    tasks: _items(j, 'tasks', TaskItem.fromJson),
  );
}

class Project {
  String id, courseId, title, description;
  List<ProjectPhase> phases;
  Project({
    required this.id,
    required this.courseId,
    required this.title,
    this.description = '',
    List<ProjectPhase>? phases,
  }) : phases = phases ?? [];
  double get progress => phases.isEmpty
      ? 0
      : phases.fold<double>(0, (sum, p) => sum + p.progress) / phases.length;
  Json toJson() => {
    'id': id,
    'courseId': courseId,
    'title': title,
    'description': description,
    'phases': phases.map((v) => v.toJson()).toList(),
  };
  factory Project.fromJson(Json j) => Project(
    id: _text(j, 'id'),
    courseId: _text(j, 'courseId'),
    title: _text(j, 'title'),
    description: _text(j, 'description'),
    phases: _items(j, 'phases', ProjectPhase.fromJson),
  );
}

class Exam {
  String id, courseId, title, type, room, topics, seat, description;
  DateTime date;
  double preparation;
  Exam({
    required this.id,
    required this.courseId,
    required this.title,
    required this.date,
    this.type = 'میان‌ترم',
    this.room = '',
    this.topics = '',
    this.seat = '',
    this.description = '',
    this.preparation = 0,
  });
  Json toJson() => {
    'id': id,
    'courseId': courseId,
    'title': title,
    'type': type,
    'date': date.toIso8601String(),
    'room': room,
    'topics': topics,
    'seat': seat,
    'description': description,
    'preparation': preparation,
  };
  factory Exam.fromJson(Json j) => Exam(
    id: _text(j, 'id'),
    courseId: _text(j, 'courseId'),
    title: _text(j, 'title'),
    date: _date(j, 'date'),
    type: _text(j, 'type', 'میان‌ترم'),
    room: _text(j, 'room'),
    topics: _text(j, 'topics'),
    seat: _text(j, 'seat'),
    description: _text(j, 'description'),
    preparation: _number(j, 'preparation'),
  );
}

class CampusEvent {
  String id, title, category, location, description;
  DateTime date;
  bool reminder;
  CampusEvent({
    required this.id,
    required this.title,
    required this.date,
    this.category = 'شخصی',
    this.location = '',
    this.description = '',
    this.reminder = false,
  });
  Json toJson() => {
    'id': id,
    'title': title,
    'category': category,
    'location': location,
    'description': description,
    'date': date.toIso8601String(),
    'reminder': reminder,
  };
  factory CampusEvent.fromJson(Json j) => CampusEvent(
    id: _text(j, 'id'),
    title: _text(j, 'title'),
    date: _date(j, 'date'),
    category: _text(j, 'category', 'شخصی'),
    location: _text(j, 'location'),
    description: _text(j, 'description'),
    reminder: _flag(j, 'reminder'),
  );
}

class Semester {
  String id, title;
  DateTime start, end;
  bool archived;
  double? gpa;
  int credits;
  Semester({
    required this.id,
    required this.title,
    required this.start,
    required this.end,
    this.archived = false,
    this.gpa,
    this.credits = 0,
  });
  Json toJson() => {
    'id': id,
    'title': title,
    'start': start.toIso8601String(),
    'end': end.toIso8601String(),
    'archived': archived,
    'gpa': gpa,
    'credits': credits,
  };
  factory Semester.fromJson(Json j) => Semester(
    id: _text(j, 'id'),
    title: _text(j, 'title'),
    start: _date(j, 'start'),
    end: _date(j, 'end'),
    archived: _flag(j, 'archived'),
    gpa: j['gpa'] == null ? null : _number(j, 'gpa'),
    credits: _integer(j, 'credits'),
  );
}
