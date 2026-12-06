import 'dart:convert';

import 'package:campus_life/app.dart';
import 'package:campus_life/core/persian_date.dart';
import 'package:campus_life/data/campus_store.dart';
import 'package:campus_life/data/local_storage.dart';
import 'package:campus_life/data/models.dart';
import 'package:campus_life/screens/course_pages.dart';
import 'package:campus_life/screens/planning_pages.dart';
import 'package:campus_life/screens/settings_pages.dart';
import 'package:campus_life/ui/components.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await (FontLoader('BNazanin')
          ..addFont(rootBundle.load('assets/fonts/BNazanin.ttf'))
          ..addFont(rootBundle.load('assets/fonts/BNazanin-Bold.ttf')))
        .load();
  });

  for (final config in [
    (const Size(320, 700), ThemeMode.light, 'fa'),
    (const Size(412, 892), ThemeMode.dark, 'fa'),
    (const Size(320, 700), ThemeMode.dark, 'en'),
  ]) {
    testWidgets(
      'main tabs render at ${config.$1}, ${config.$2}, ${config.$3}',
      (tester) async {
        final store = _store()
          ..themeMode = config.$2
          ..language = config.$3;
        await _start(tester, store, size: config.$1);
        final english = config.$3 == 'en';
        for (final label
            in english
                ? ['Schedule', 'Courses', 'Calendar', 'Profile', 'Home']
                : ['برنامه', 'دروس', 'تقویم', 'پروفایل', 'خانه']) {
          await _tap(tester, find.text(label).last);
          expect(tester.takeException(), isNull, reason: 'tab $label');
        }
        expect(
          Directionality.of(tester.element(find.byType(DashboardPage))),
          english ? TextDirection.ltr : TextDirection.rtl,
        );
        final theme = Theme.of(tester.element(find.byType(DashboardPage)));
        expect(
          theme.brightness,
          config.$2 == ThemeMode.dark ? Brightness.dark : Brightness.light,
        );
        await _dispose(tester);
      },
    );
  }

  testWidgets('Persian storage metrics stay in right-to-left reading order', (
    tester,
  ) async {
    await _start(tester, _store(), size: const Size(320, 700));
    await _open(tester, const DataPage());
    final size = find.textContaining(RegExp(r'[۰-۹]+٫[۰-۹] کیلوبایت'));
    final courses = find.text('۷ درس');
    final assignments = find.text('۱ تمرین');
    expect(size, findsOneWidget);
    expect(
      tester.getTopRight(size).dx,
      greaterThan(tester.getTopRight(courses).dx),
    );
    expect(
      tester.getTopRight(courses).dx,
      greaterThan(tester.getTopRight(assignments).dx),
    );
    expect(find.textContaining(' KB'), findsNothing);
    expect(tester.takeException(), isNull);
    await _dispose(tester);
  });

  testWidgets('time entry accepts Persian and Arabic-Indic digits', (
    tester,
  ) async {
    await _start(tester, _store());
    final chosen = pickCampusTime(
      tester.element(find.byType(DashboardPage)),
      const TimeOfDay(hour: 19, minute: 5),
    );
    await tester.pumpAndSettle();
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), '۲۳');
    await tester.enterText(fields.at(1), '٥٩');
    await _tap(tester, find.text('تأیید'));
    expect(await chosen, const TimeOfDay(hour: 23, minute: 59));
  });

  testWidgets(
    'overlapping class warns before saving and requires confirmation',
    (tester) async {
      final store = _store();
      store.activeCourses.first.sessions.add(
        ClassSession(id: 'test-conflict', day: 0, start: '08:00', end: '10:00'),
      );
      await _start(tester, store);
      await _tap(tester, find.text('دروس').last);
      await _tap(tester, find.byTooltip('افزودن درس'));
      await tester.enterText(find.byType(TextFormField).first, 'Overlap test');
      await _tap(tester, find.text('افزودن جلسه'));
      await _tap(tester, find.text('ثبت'));
      await _tap(tester, find.text('ذخیره درس'));
      expect(find.text('تداخل ساعت کلاس‌ها'), findsOneWidget);
      expect(find.textContaining('کارگاه عمومی:'), findsOneWidget);
      expect(store.activeCourses.length, 7);
      await _tap(tester, find.text('انصراف').last);
      expect(store.activeCourses.length, 7);
      await _tap(tester, find.text('ذخیره درس'));
      await _tap(tester, find.text('تأیید'));
      expect(store.activeCourses.length, 8);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'course create validates, saves, and edit cancellation leaves persisted values intact',
    (tester) async {
      final disk = MemoryLocalStorage();
      final store = _store(storage: disk);
      await _start(tester, store);
      await _tap(tester, find.text('دروس').last);
      await _tap(tester, find.byTooltip('افزودن درس'));
      await _tap(tester, find.text('ذخیره درس'));
      expect(find.text('این فیلد الزامی است / Required'), findsOneWidget);
      await tester.enterText(
        find.byType(TextFormField).at(0),
        'آزمایش رابط کاربری',
      );
      await tester.enterText(find.byType(TextFormField).at(1), 'TEST123');
      await tester.enterText(find.byType(TextFormField).at(2), 'استاد نمونه');
      await _tap(tester, find.text('ذخیره درس'));
      expect(store.activeCourses.length, 8);
      final created = store.activeCourses.last;
      expect(created.code, 'TEST123');
      await tester.enterText(find.byType(TextField).first, created.title);
      await tester.pumpAndSettle();
      await _tap(
        tester,
        find.descendant(
          of: find.byType(CourseTile),
          matching: find.text(created.title),
        ),
      );
      expect(find.byType(CourseDetailsPage), findsOneWidget);
      await _tap(tester, find.byType(PopupMenuButton<String>).first);
      await _tap(tester, find.text('ویرایش درس'));
      await tester.enterText(find.byType(TextFormField).first, 'ویرایش لغوشده');
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(created.title, 'آزمایش رابط کاربری');
      expect(
        (jsonDecode(disk.value!)['courses'] as List).last['title'],
        created.title,
      );
      await _tap(tester, find.byType(PopupMenuButton<String>).first);
      await _tap(tester, find.text('ویرایش درس'));
      await tester.enterText(
        find.byType(TextFormField).first,
        'درس ویرایش‌شده',
      );
      await _tap(tester, find.text('ذخیره درس'));
      expect(created.title, 'درس ویرایش‌شده');
      expect(
        (jsonDecode(disk.value!)['courses'] as List).last['title'],
        created.title,
      );
      expect(tester.takeException(), isNull);
      await _dispose(tester);
    },
  );

  testWidgets(
    'assignment checklist, complete and reopen update shared data and survive reload',
    (tester) async {
      final disk = MemoryLocalStorage();
      final store = _store(storage: disk);
      await _start(tester, store);
      final assignment = store.assignments.first;
      await _open(
        tester,
        CourseDetailsPage(
          course: store.courses.firstWhere(
            (course) => course.id == assignment.courseId,
          ),
          initialTab: 1,
        ),
      );
      await _tap(tester, find.text(assignment.checklist.last.title));
      expect(assignment.progress, 1);
      expect(assignment.completed, isFalse);
      await _tap(tester, find.text('ثبت انجام‌شده'));
      expect(assignment.completed, isTrue);
      await _tap(tester, find.text('بازگشایی'));
      expect(assignment.completed, isFalse);
      await _tap(tester, find.text(assignment.checklist.first.title));
      expect(assignment.progress, closeTo(2 / 3, .001));
      final reload = CampusStore(storage: disk);
      await reload.load();
      expect(reload.assignments.first.completed, isFalse);
      expect(reload.assignments.first.checklist.first.done, isFalse);
      expect(tester.takeException(), isNull);
      await _dispose(tester);
    },
  );

  testWidgets(
    'extending a deadline preserves original date and records reason',
    (tester) async {
      final store = _store();
      await _start(tester, store);
      final assignment = store.assignments.first;
      final original = assignment.deadline;
      final oldExtension = assignment.extendedDeadline!;
      await _open(
        tester,
        CourseDetailsPage(
          course: store.courses.firstWhere(
            (course) => course.id == assignment.courseId,
          ),
          initialTab: 1,
        ),
      );
      await _tap(tester, find.text('تمدید مهلت'));
      await tester.enterText(
        find.byType(TextFormField).first,
        'تمدید برای تکمیل آزمون‌ها',
      );
      await _tap(tester, find.text('ثبت تمدید'));
      expect(assignment.deadline, original);
      expect(
        assignment.extendedDeadline,
        oldExtension.add(const Duration(days: 3)),
      );
      expect(assignment.extensionReason, 'تمدید برای تکمیل آزمون‌ها');
      expect(tester.takeException(), isNull);
      await _dispose(tester);
    },
  );

  testWidgets('project task and exam slider edits persist', (tester) async {
    final disk = MemoryLocalStorage();
    final store = _store(storage: disk);
    await _start(tester, store);
    final project = store.projects.last;
    await _open(tester, ProjectDetailsPage(project: project));
    await _tap(tester, find.text(project.phases.first.tasks.first.title));
    expect(project.progress, .5);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    final exam = store.exams.first;
    await _open(
      tester,
      CourseDetailsPage(
        course: store.courses.firstWhere((c) => c.id == exam.courseId),
        initialTab: 3,
      ),
    );
    final slider = find.byType(Slider).first;
    await tester.ensureVisible(slider);
    await tester.pumpAndSettle();
    await tester.drag(slider, const Offset(-90, 0));
    await tester.pumpAndSettle();
    expect(exam.preparation, greaterThan(.4));
    final reload = CampusStore(storage: disk);
    await reload.load();
    expect(reload.projects.last.progress, .5);
    expect(reload.exams.first.preparation, exam.preparation);
    expect(tester.takeException(), isNull);
    await _dispose(tester);
  });

  testWidgets(
    'calendar selection opens event details and reminder changes persist',
    (tester) async {
      final disk = MemoryLocalStorage();
      final store = _store(storage: disk);
      final today = DateTime.now();
      final event = CampusEvent(
        id: 'calendar-test',
        title: 'جلسه آزمون تقویم',
        date: DateTime(today.year, today.month, today.day, 15),
        location: 'دانشکده',
      );
      store.events.add(event);
      await _start(tester, store);
      await _tap(tester, find.text('تقویم').last);
      final cells = find.byWidgetPredicate(
        (w) =>
            w is Semantics &&
            w.properties.label?.startsWith('${dateLabel(today)}، امروز,') ==
                true,
      );
      expect(cells, findsOneWidget);
      await _tap(tester, cells);
      await _tap(tester, find.text(event.title));
      expect(find.byType(EventDetailsPage), findsOneWidget);
      final reminder = find.byType(SwitchListTile);
      await _tap(tester, reminder);
      expect(event.reminder, isTrue);
      final reload = CampusStore(storage: disk);
      await reload.load();
      expect(reload.events.last.reminder, isTrue);
      expect(tester.takeException(), isNull);
      await _dispose(tester);
    },
  );

  testWidgets(
    'editing duplicate checklist titles keeps unique IDs and reopens completed work',
    (tester) async {
      final disk = MemoryLocalStorage();
      final store = _store(storage: disk);
      final assignment = store.assignments.first;
      assignment.checklist = [
        TaskItem(id: 'duplicate-q1', title: 'سؤال مشابه', done: true),
        TaskItem(id: 'duplicate-q2', title: 'سؤال مشابه', done: true),
      ];
      assignment.completed = true;
      final project = store.projects.last;
      final phase = project.phases.first;
      phase.tasks = [
        TaskItem(id: 'duplicate-t1', title: 'کار مشابه', done: true),
        TaskItem(id: 'duplicate-t2', title: 'کار مشابه', done: true),
      ];
      phase.completed = true;
      await _start(tester, store, size: const Size(320, 700));
      await _open(
        tester,
        CourseDetailsPage(
          course: store.courses.firstWhere(
            (course) => course.id == assignment.courseId,
          ),
          initialTab: 1,
        ),
      );
      await _tap(tester, find.byTooltip('گزینه‌های تمرین'));
      await _tap(tester, find.text('ویرایش'));
      await tester.enterText(
        find.byType(TextFormField).at(2),
        'سؤال مشابه\nسؤال مشابه\nسؤال تازه',
      );
      await _tap(tester, find.text('ذخیره تمرین'));
      expect(assignment.checklist.map((t) => t.id).toSet().length, 3);
      expect(assignment.checklist.take(2).map((t) => t.id), [
        'duplicate-q1',
        'duplicate-q2',
      ]);
      expect(assignment.checklist.map((t) => t.done), [true, true, false]);
      expect(assignment.completed, isFalse);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await _open(tester, ProjectDetailsPage(project: project));
      await _tap(tester, find.byType(PopupMenuButton<String>).first);
      await _tap(tester, find.text('ویرایش'));
      await tester.enterText(
        find.byType(TextFormField).at(1),
        'کار مشابه\nکار مشابه\nکار تازه',
      );
      await _tap(tester, find.text('ذخیره فاز'));
      expect(phase.tasks.map((t) => t.id).toSet().length, 3);
      expect(phase.tasks.take(2).map((t) => t.id), [
        'duplicate-t1',
        'duplicate-t2',
      ]);
      expect(phase.tasks.map((t) => t.done), [true, true, false]);
      expect(phase.completed, isFalse);
      final restored = CampusStore(storage: disk);
      await restored.load();
      expect(restored.lastError, isNull);
      expect(restored.assignments.first.completed, isFalse);
      expect(restored.projects.last.phases.first.completed, isFalse);
      expect(
        restored.assignments.first.checklist.map((t) => t.id).toSet().length,
        3,
      );
      expect(
        restored.projects.last.phases.first.tasks
            .map((t) => t.id)
            .toSet()
            .length,
        3,
      );
      expect(tester.takeException(), isNull);
      await _dispose(tester);
    },
  );
}

CampusStore _store({LocalStorage? storage}) {
  final store = CampusStore(storage: storage ?? MemoryLocalStorage())
    ..onboarded = true;
  final assignment = store.assignments.first;
  assignment.deadline = DateTime.now().add(const Duration(days: 3));
  assignment.extendedDeadline = assignment.deadline.add(
    const Duration(days: 2),
  );
  for (final item in assignment.checklist.take(2)) {
    item.done = true;
  }
  store.exams.first.preparation = .4;
  store.projects.add(
    Project(
      id: 'test-project',
      courseId: assignment.courseId,
      title: 'پروژهٔ آزمایشی',
      phases: [
        ProjectPhase(
          id: 'test-phase',
          title: 'فاز نخست',
          deadline: assignment.deadline,
          tasks: [
            TaskItem(id: 'test-task-1', title: 'وظیفهٔ اول'),
            TaskItem(id: 'test-task-2', title: 'وظیفهٔ دوم'),
          ],
        ),
      ],
    ),
  );
  return store;
}

Future<void> _start(
  WidgetTester tester,
  CampusStore store, {
  Size size = const Size(412, 892),
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(CampusLifeApp(store: store));
  await tester.pumpAndSettle();
  expect(tester.takeException(), isNull);
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _open(WidgetTester tester, Widget page) async {
  openPage(tester.element(find.byType(DashboardPage)), page);
  await tester.pumpAndSettle();
}

Future<void> _dispose(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pumpAndSettle();
}
