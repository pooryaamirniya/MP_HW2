import 'package:campus_life/data/campus_store.dart';
import 'package:campus_life/data/device_reminders.dart';
import 'package:campus_life/data/local_storage.dart';
import 'package:campus_life/data/models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('reminders follow extensions, completion, event toggles and semester archive', () {
    final now = DateTime(2026, 12, 5, 10);
    final store = CampusStore(storage: MemoryLocalStorage())
      ..reminderMinutes = 30;
    final assignment = store.assignments.first
      ..deadline = now.add(const Duration(hours: 1))
      ..extendedDeadline = now.add(const Duration(hours: 4));
    final event = CampusEvent(
      id: 'one-off',
      title: 'Local workshop',
      date: now.add(const Duration(hours: 2)),
      reminder: true,
    );
    store.events.add(event);
    Map<String, Map<String, Object>> pending() => {
      for (final item in DeviceReminders.pendingReminders(store, now: now))
        item['id']! as String: item,
    };

    final id = 'assignment:${assignment.id}';
    expect(
      pending()[id]!['due'],
      assignment.extendedDeadline!.millisecondsSinceEpoch,
    );
    expect(
      pending()[id]!['time'],
      assignment.effectiveDeadline
          .subtract(const Duration(minutes: 30))
          .millisecondsSinceEpoch,
    );
    assignment.extendedDeadline = assignment.effectiveDeadline.add(
      const Duration(days: 3),
    );
    expect(
      pending()[id]!['due'],
      assignment.effectiveDeadline.millisecondsSinceEpoch,
    );
    assignment.completed = true;
    expect(pending(), isNot(contains(id)));
    expect(pending(), contains('event:${event.id}'));
    event.reminder = false;
    expect(pending(), isNot(contains('event:${event.id}')));
    event.reminder = true;
    store.activeSemester!.archived = true;
    expect(pending().keys, everyElement(startsWith('event:')));
    expect(pending(), contains('event:${event.id}'));
  });
}
