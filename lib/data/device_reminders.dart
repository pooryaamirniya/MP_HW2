import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'campus_store.dart';

class DeviceReminders {
  DeviceReminders._();
  static const _channel = MethodChannel('campuslife/reminders');

  static bool get supported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static Future<bool> requestPermission() async {
    if (!supported) return false;
    try {
      return await _channel.invokeMethod<bool>('requestPermission') ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  static void bind(CampusStore store) {
    if (!supported) return;
    void sync() {
      unawaited(_replace(store));
    }

    store.addListener(sync);
    unawaited(_replace(store, restore: true));
  }

  static Future<void> _replace(
    CampusStore store, {
    bool restore = false,
  }) async {
    final items = store.deviceRemindersEnabled ? pendingReminders(store) : [];
    try {
      await _channel.invokeMethod<void>(
        restore ? 'restore' : 'replace',
        jsonEncode(items),
      );
    } on PlatformException catch (error) {
      debugPrint('CampusLife notification scheduling: ${error.code}');
    } on MissingPluginException {
      // Other platform runners and tests do not provide the Android channel.
    }
  }

  @visibleForTesting
  static List<Map<String, Object>> pendingReminders(
    CampusStore store, {
    DateTime? now,
  }) {
    final reference = now ?? DateTime.now();
    final lead = Duration(minutes: store.reminderMinutes);
    final courses = {
      for (final course in store.activeCourses) course.id: course.title,
    };
    final reminders =
        <
          ({
            String id,
            String title,
            String detail,
            DateTime time,
            DateTime due,
          })
        >[];
    void add(String id, String title, String detail, DateTime due) {
      if (!due.isAfter(reference)) return;
      final advance = due.subtract(lead);
      reminders.add((
        id: id,
        title: title,
        detail: detail,
        due: due,
        time: advance,
      ));
    }

    for (final assignment in store.assignments) {
      final course = courses[assignment.courseId];
      if (course != null && !assignment.completed) {
        add(
          'assignment:${assignment.id}',
          assignment.title,
          course,
          assignment.effectiveDeadline,
        );
      }
    }
    for (final project in store.projects) {
      if (!courses.containsKey(project.courseId)) continue;
      for (final phase in project.phases) {
        if (!phase.completed) {
          add(
            'phase:${project.id}:${phase.id}',
            phase.title,
            project.title,
            phase.deadline,
          );
        }
      }
    }
    for (final exam in store.exams) {
      final course = courses[exam.courseId];
      if (course != null) add('exam:${exam.id}', exam.title, course, exam.date);
    }
    for (final event in store.events) {
      if (event.reminder) {
        add('event:${event.id}', event.title, event.location, event.date);
      }
    }
    reminders.sort((a, b) => a.time.compareTo(b.time));
    return [
      for (final reminder in reminders.take(100))
        {
          'id': reminder.id,
          'title': reminder.title,
          'detail': reminder.detail,
          'time': reminder.time.millisecondsSinceEpoch,
          'due': reminder.due.millisecondsSinceEpoch,
        },
    ];
  }
}
