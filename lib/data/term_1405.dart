import '../core/persian_date.dart';
import 'models.dart';

const initialTermId = 'fall-1405-registered';
const _mobileCode = '40429';

String _courseId(String code) => '14051-$code';

DateTime _date(int month, int day, [int hour = 0, int minute = 0]) {
  final date = JalaliDate(1405, month, day).toGregorian();
  return DateTime(date.year, date.month, date.day, hour, minute);
}

Semester initialSemester(List<Course> courses) => Semester(
  id: initialTermId,
  title: 'نیم‌سال اول ۱۴۰۵',
  start: _date(7, 1),
  end: _date(11, 7),
  credits: courses.fold(0, (total, course) => total + course.credits),
);

List<Course> initialCourses() {
  Course course(
    String code,
    String title,
    String instructor,
    String group,
    int credits,
    int color, [
    List<int> days = const [],
    String start = '',
    String end = '',
  ]) => Course(
    id: _courseId(code),
    semesterId: initialTermId,
    code: code,
    title: title,
    instructor: instructor,
    group: group,
    credits: credits,
    colorValue: color,
    sessions: [
      for (final day in days)
        ClassSession(id: '14051-$code-$day', day: day, start: start, end: end),
    ],
  );

  // Session day indices use Saturday = 0.
  return [
    course(
      '33018',
      'کارگاه عمومی',
      'محمد حمیدی',
      '4',
      1,
      0xFFD97706,
      [4],
      '13:30',
      '16:30',
    ),
    course('37514', 'دانش خانواده و جمعیت', 'امید آهنجی', '2', 0, 0xFF475569),
    course(
      '40353',
      'طراحی VLSI',
      'شاهین حسابی',
      '1',
      3,
      0xFF7C3AED,
      [1, 3],
      '15:00',
      '16:30',
    ),
    course(
      '37622',
      'تاریخ امامت',
      'مرتضی میرکو',
      '6',
      2,
      0xFF0D9488,
      [4],
      '10:00',
      '12:00',
    ),
    course(
      '40441',
      'امنیت داده و شبکه',
      'سولماز سلیمی',
      '1',
      3,
      0xFFDB2777,
      [0, 2],
      '16:30',
      '18:00',
    ),
    course(
      '40453',
      'سیستم‌های بی‌درنگ',
      'سپیده صفری',
      '1',
      3,
      0xFF2563EB,
      [1, 3],
      '13:30',
      '15:00',
    ),
    course(
      _mobileCode,
      'برنامه‌سازی موبایل',
      'علی نجیمی',
      '1',
      3,
      0xFF0D9488,
      [1, 3],
      '09:00',
      '10:30',
    ),
  ];
}

List<Exam> initialExams() {
  Exam finalExam(
    String code,
    String courseTitle,
    int month,
    int day,
    int hour,
  ) => Exam(
    id: '14051-$code-final',
    courseId: _courseId(code),
    title: 'پایان‌ترم $courseTitle',
    date: _date(month, day, hour),
    type: 'پایان‌ترم',
  );

  return [
    finalExam('37514', 'دانش خانواده و جمعیت', 10, 26, 13),
    finalExam(_mobileCode, 'برنامه‌سازی موبایل', 10, 27, 9),
    finalExam('40353', 'طراحی VLSI', 11, 1, 15),
    finalExam('40441', 'امنیت داده و شبکه', 11, 5, 15),
    finalExam('37622', 'تاریخ امامت', 11, 7, 13),
    finalExam('40453', 'سیستم‌های بی‌درنگ', 11, 7, 15),
  ];
}

Assignment initialAssignment() => Assignment(
  id: '14051-mobile-hw2',
  courseId: _courseId(_mobileCode),
  title: 'تمرین دوم: رابط کاربری CampusLife',
  description:
      'پیاده‌سازی رابط کاربری مطابق طرح Figcraft. '
      'مهلت عادی ۶ آذر و آخرین روز تحویل با تأخیر ۱۳ آذر است.',
  // The announcement specifies the day, so the app uses the end of that day.
  deadline: _date(9, 6, 23, 59),
  assignedAt: _date(8, 22),
  checklist: [
    TaskItem(id: 'hw2-source', title: 'سورس کامل پروژه'),
    TaskItem(id: 'hw2-apk', title: 'فایل قابل نصب برنامه'),
    TaskItem(id: 'hw2-presentation', title: 'آماده‌سازی ارائه'),
  ],
);
