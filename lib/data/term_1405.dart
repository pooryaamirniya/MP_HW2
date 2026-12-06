import '../core/persian_date.dart';
import 'models.dart';

const initialTermId = 'fall-1405-design';
const designMajor = 'مهندسی کامپیوتر';
const designGpa = 18.45;

const _structuresId = 'design-ds';
const _systemsId = 'design-os';
const _databaseId = 'design-db';
const _networkId = 'design-net';
const _webId = 'design-web';

DateTime _aban(int day, [int hour = 23, int minute = 59]) {
  final date = JalaliDate(1405, 8, day).toGregorian();
  return DateTime(date.year, date.month, date.day, hour, minute);
}

List<Semester> initialSemesters(List<Course> courses) => [
  Semester(
    id: initialTermId,
    title: 'نیم‌سال اول ۱۴۰۵',
    start: const JalaliDate(1405, 7, 1).toGregorian(),
    end: const JalaliDate(1405, 10, 30).toGregorian(),
    credits: courses.fold(0, (total, course) => total + course.credits),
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

List<Course> initialCourses() {
  // Session day indices use Saturday = 0.
  ClassSession session(
    String id,
    int day,
    String start,
    String end, {
    String room = '',
  }) => ClassSession(id: id, day: day, start: start, end: end, room: room);

  return [
    Course(
      id: _structuresId,
      semesterId: initialTermId,
      title: 'ساختمان داده‌ها',
      code: 'CE204',
      instructor: 'دکتر محمدی',
      room: 'کلاس ۱۰۲',
      colorValue: 0xFF2563EB,
      sessions: [
        session('design-ds-sat', 0, '08:00', '10:00', room: 'کلاس ۱۰۲'),
        session('design-ds-mon', 2, '08:00', '10:00', room: 'کلاس ۱۰۲'),
      ],
    ),
    Course(
      id: _systemsId,
      semesterId: initialTermId,
      title: 'سیستم‌های عامل',
      instructor: 'دکتر حسینی',
      room: 'کلاس ۲۰۴',
      colorValue: 0xFF0D9488,
      sessions: [
        session('design-os-mon', 2, '13:30', '15:30', room: 'کلاس ۲۰۴'),
        session('design-os-wed', 4, '13:30', '15:30', room: 'کلاس ۲۰۴'),
      ],
    ),
    Course(
      id: _databaseId,
      semesterId: initialTermId,
      title: 'پایگاه داده‌ها',
      instructor: 'دکتر کریمی',
      colorValue: 0xFF7C3AED,
      sessions: [
        session('design-db-sun', 1, '10:00', '12:00'),
        session('design-db-tue', 3, '10:00', '12:00'),
      ],
    ),
    Course(
      id: _networkId,
      semesterId: initialTermId,
      title: 'شبکه‌های کامپیوتری',
      instructor: 'مهندس اکبری',
      colorValue: 0xFFD97706,
      sessions: [session('design-net-tue', 3, '14:00', '16:00')],
    ),
    // The calendar supplies the title. The four visible cards account for
    // 12 of the 18 credits shown in the course list header.
    Course(
      id: _webId,
      semesterId: initialTermId,
      title: 'طراحی وب',
      credits: 6,
      colorValue: 0xFFDB2777,
    ),
  ];
}

List<Assignment> initialAssignments() => [
  Assignment(
    id: 'design-avl',
    courseId: _structuresId,
    title: 'تمرین ۳: درخت جستجو و AVL',
    deadline: _aban(22),
    extendedDeadline: _aban(25),
    extensionReason: 'هماهنگی با استاد جهت تکمیل پیاده‌سازی',
    checklist: [
      TaskItem(
        id: 'design-avl-1',
        title: 'سوال ۱: درج و حذف در BST',
        done: true,
      ),
      TaskItem(id: 'design-avl-2', title: 'سوال ۲: پیمایش درخت', done: true),
      TaskItem(id: 'design-avl-3', title: 'سوال ۳: چرخش‌های AVL'),
    ],
  ),
  Assignment(
    id: 'design-web-3',
    courseId: _webId,
    title: 'تمرین ۳ طراحی وب',
    deadline: _aban(19),
  ),
  Assignment(
    id: 'design-os-practice',
    courseId: _systemsId,
    title: 'تمرین زمان‌بندی و همگام‌سازی',
    deadline: _aban(30),
  ),
];

List<Project> initialProjects() => [
  Project(
    id: 'design-search-project',
    courseId: _structuresId,
    title: 'ساختار جستجو',
    phases: [
      ProjectPhase(
        id: 'design-search-phase',
        title: 'ساختار جستجو',
        deadline: _aban(30),
        tasks: [
          TaskItem(id: 'design-search-task-1', title: 'انتخاب ساختار جستجو'),
          TaskItem(id: 'design-search-task-2', title: 'پیاده‌سازی و آزمون'),
        ],
      ),
    ],
  ),
  Project(
    id: 'design-file-system',
    courseId: _systemsId,
    title: 'طراحی و پیاده‌سازی سیستم فایل',
    phases: [
      ProjectPhase(id: 'design-fs-1', title: 'طراحی', deadline: _aban(30)),
      ProjectPhase(
        id: 'design-fs-2',
        title: 'پیاده‌سازی',
        deadline: _aban(30).add(const Duration(days: 6)),
      ),
      ProjectPhase(
        id: 'design-fs-3',
        title: 'آزمون',
        deadline: _aban(30).add(const Duration(days: 12)),
      ),
    ],
  ),
  Project(id: 'design-socket', courseId: _networkId, title: 'پروژه سوکت'),
];

List<Exam> initialExams() => [
  Exam(
    id: 'design-os-midterm',
    courseId: _systemsId,
    title: 'میان‌ترم سیستم‌های عامل',
    date: _aban(25, 10, 0),
    room: 'تالار ۲',
    topics: 'مدیریت فرآیندها، الگوریتم‌های زمان‌بندی پردازنده و همگام‌سازی',
  ),
];
