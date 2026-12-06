import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:campus_life/data/campus_store.dart';
import 'package:campus_life/data/local_storage.dart';
import 'package:campus_life/data/models.dart';
import 'package:campus_life/core/persian_date.dart';

void main() {
  test('initial data follows the reference screens', () {
    final store = CampusStore(storage: MemoryLocalStorage());
    expect(store.profileName, 'پوریا امیرنیا');
    expect(store.gpa, 18.45);
    expect(store.activeCourses.map((course) => course.title), [
      'ساختمان داده‌ها',
      'سیستم‌های عامل',
      'پایگاه داده‌ها',
      'شبکه‌های کامپیوتری',
      'طراحی وب',
    ]);
    expect(store.activeCourses.fold(0, (total, c) => total + c.credits), 18);
    final avl = store.assignments.first;
    expect(avl.progress, closeTo(2 / 3, .001));
    final due = JalaliDate.fromGregorian(avl.deadline);
    final extended = JalaliDate.fromGregorian(avl.extendedDeadline!);
    expect((due.year, due.month, due.day, extended.day), (1405, 8, 22, 25));
  });

  test('zero-credit elective and group survive backup', () async {
    final seed = CampusStore(storage: MemoryLocalStorage());
    seed.courses.add(
      Course(
        id: 'zero-credit-test',
        semesterId: seed.activeSemester!.id,
        title: 'درس اختیاری',
        group: '2',
        credits: 0,
      ),
    );
    final restored = CampusStore(storage: MemoryLocalStorage());
    await restored.importJson(seed.exportJson());
    final course = restored.activeCourses.singleWhere(
      (c) => c.id == 'zero-credit-test',
    );
    expect(course.group, '2');
    expect(course.credits, 0);
  });

  for (final termId in ['fall-1405', 'fall-1405-registered']) {
    test(
      'upgrading $termId keeps local edits and prepares the reference term once',
      () async {
        final disk = MemoryLocalStorage();
        final seed = CampusStore(storage: disk);
        final legacy = jsonDecode(seed.exportJson()) as Map<String, dynamic>;
        legacy['profile']['name'] = 'حسین احمدی';
        legacy['profile']['gpa'] = null;
        legacy['semesters'].first['id'] = termId;
        legacy['courses'] = [
          {
            'id': 'previous-course',
            'semesterId': termId,
            'title': 'درس ویرایش‌شده در نسخهٔ قبلی',
            'credits': 3,
          },
        ];
        legacy['assignments'] = [];
        legacy['exams'] = [];
        legacy['projects'] = [];
        disk.value = jsonEncode(legacy);

        await seed.load();
        expect(seed.lastError, isNull);
        expect(seed.profileName, 'پوریا امیرنیا');
        expect(seed.gpa, 18.45);
        expect(seed.activeCourses.length, 5);
        expect(
          seed.semesters.singleWhere((s) => s.id == termId).archived,
          true,
        );
        expect(seed.courses.first.title, 'درس ویرایش‌شده در نسخهٔ قبلی');

        final reloaded = CampusStore(storage: disk);
        await reloaded.load();
        expect(reloaded.semesters.length, 4);
        expect(reloaded.courses.length, 6);
        expect(reloaded.projects.length, 3);
      },
    );
  }

  test(
    'backup rejects PIN lengths unsupported by the four-digit lock',
    () async {
      final store = CampusStore(storage: MemoryLocalStorage());
      final backup = jsonDecode(store.exportJson()) as Map<String, dynamic>;
      backup['settings']['pinEnabled'] = true;
      backup['settings']['pin'] = '123456';
      await expectLater(
        store.importJson(jsonEncode(backup)),
        throwsFormatException,
      );
      expect(store.pinEnabled, isFalse);
    },
  );

  test(
    'all edits survive save and load including nested tasks and settings',
    () async {
      final disk = MemoryLocalStorage();
      final store = CampusStore(storage: disk);
      store.profileName = 'دانشجوی آزمایشی';
      store.themeMode = ThemeMode.dark;
      store.onboarded = true;
      for (final item in store.assignments.first.checklist) {
        item.done = true;
      }
      store.exams.first.preparation = .85;
      store.events.add(
        CampusEvent(
          id: 'custom',
          title: 'تمرین گروهی',
          date: DateTime(2026, 11, 14, 12),
        ),
      );
      await store.save();
      final loaded = CampusStore(storage: disk);
      await loaded.load();
      expect(loaded.lastError, isNull);
      expect(loaded.profileName, 'دانشجوی آزمایشی');
      expect(loaded.themeMode, ThemeMode.dark);
      expect(loaded.onboarded, isTrue);
      expect(loaded.assignments.first.progress, 1);
      expect(loaded.exams.first.preparation, .85);
      expect(loaded.events.last.title, 'تمرین گروهی');
      expect(loaded.activeCourses.fold(0, (sum, c) => sum + c.credits), 18);
    },
  );

  test('backup round trip retains every collection', () async {
    final store = CampusStore(storage: MemoryLocalStorage());
    final restored = CampusStore(storage: MemoryLocalStorage());
    await restored.importJson(store.exportJson());
    for (final key in [
      'semesters',
      'courses',
      'assignments',
      'projects',
      'exams',
      'events',
      'profile',
      'settings',
    ]) {
      expect(
        jsonDecode(restored.exportJson())[key],
        jsonDecode(store.exportJson())[key],
      );
    }
  });

  test(
    'invalid import does not partially replace live or persisted data',
    () async {
      final disk = MemoryLocalStorage();
      final store = CampusStore(storage: disk);
      await store.save();
      final originalDisk = disk.value;
      final backup = jsonDecode(store.exportJson()) as Map<String, dynamic>;
      backup['profile']['name'] = 'نام جدید';
      backup['courses'][0]['semesterId'] = 'missing-semester';
      await expectLater(
        store.importJson(jsonEncode(backup)),
        throwsFormatException,
      );
      expect(store.profileName, 'پوریا امیرنیا');
      expect(disk.value, originalDisk);
      await expectLater(store.importJson('{'), throwsFormatException);
      expect(store.activeCourses.length, 5);
    },
  );

  test(
    'computed assignment status respects completion, extension and deadline',
    () {
      final deadline = DateTime(2026, 11, 13, 23, 59);
      final assignment = Assignment(
        id: 'test',
        courseId: 'ds',
        title: 'آزمایش',
        deadline: deadline,
        checklist: [
          TaskItem(id: 'q1', title: 'سوال ۱'),
          TaskItem(id: 'q2', title: 'سوال ۲'),
        ],
      );
      expect(assignment.statusAt(deadline), 'شروع‌نشده');
      assignment.checklist.first.done = true;
      expect(assignment.statusAt(deadline), 'در حال انجام');
      expect(assignment.progress, .5);
      expect(
        assignment.statusAt(deadline.add(const Duration(seconds: 1))),
        'عقب‌افتاده',
      );
      assignment.extendedDeadline = deadline.add(const Duration(days: 3));
      expect(
        assignment.statusAt(deadline.add(const Duration(days: 1))),
        'تمدیدشده',
      );
      assignment.completed = true;
      expect(
        assignment.statusAt(deadline.add(const Duration(days: 10))),
        'انجام‌شده',
      );
      expect(assignment.progress, 1);
    },
  );

  test(
    'rapid saves preserve newest state even when first write is slower',
    () async {
      final disk = _SlowDisk();
      final store = CampusStore(storage: disk);
      var notifications = 0;
      store.addListener(() {
        notifications++;
      });
      store.profileName = 'ویرایش اول';
      final first = store.save();
      store.profileName = 'ویرایش دوم';
      final second = store.save();
      expect(notifications, 2);
      await Future.wait([first, second]);
      expect(jsonDecode(disk.value!)['profile']['name'], 'ویرایش دوم');
    },
  );

  test(
    'corrupt stored data remains intact and seed state stays available',
    () async {
      final disk = MemoryLocalStorage()..value = 'broken JSON';
      final store = CampusStore(storage: disk);
      await store.load();
      expect(store.lastError, isNotNull);
      expect(store.activeCourses.length, 5);
      expect(disk.value, 'broken JSON');
    },
  );
}

class _SlowDisk extends MemoryLocalStorage {
  int count = 0;
  @override
  Future<void> write(String value) async {
    count++;
    await Future<void>.delayed(Duration(milliseconds: count == 1 ? 20 : 1));
    await super.write(value);
  }
}
