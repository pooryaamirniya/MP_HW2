import 'package:flutter/material.dart';

import '../core/persian_date.dart';
import '../data/models.dart';
import '../ui/components.dart';
import '../ui/editors.dart';
import 'course_pages.dart';

const _englishDays = [
  'Saturday',
  'Sunday',
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
];
const _englishMonths = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

DateTime _dateOnly(DateTime date) => DateTime(date.year, date.month, date.day);

int _dayIndex(DateTime date) => (date.weekday + 1) % 7;

int _minutes(String value) {
  final parts = value.split(':');
  if (parts.length != 2) return 0;
  return (int.tryParse(parts[0]) ?? 0) * 60 + (int.tryParse(parts[1]) ?? 0);
}

String _digits(BuildContext context, Object value) =>
    context.english ? value.toString() : fa(value);

String _time(BuildContext context, DateTime date) => context.english
    ? '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}'
    : timeLabel(date);

String _date(BuildContext context, DateTime date) => context.english
    ? '${date.day} ${_englishMonths[date.month - 1]} ${date.year}'
    : dateLabel(date);

String _weekday(BuildContext context, DateTime date) =>
    context.english ? _englishDays[_dayIndex(date)] : weekdayName(date);

Color _courseColor(BuildContext context, Course course) {
  final color = Color(course.colorValue);
  return Theme.of(context).brightness == Brightness.dark
      ? Color.lerp(color, Colors.white, .27)!
      : color;
}

class _ScheduledClass {
  final Course course;
  final ClassSession session;
  const _ScheduledClass(this.course, this.session);

  bool overlaps(_ScheduledClass other) =>
      _minutes(session.start) < _minutes(other.session.end) &&
      _minutes(other.session.start) < _minutes(session.end);
}

class TimetablePage extends StatefulWidget {
  const TimetablePage({super.key});

  @override
  State<TimetablePage> createState() => _TimetablePageState();
}

class _TimetablePageState extends State<TimetablePage> {
  int _day = _dayIndex(DateTime.now());

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final colors = Theme.of(context).colorScheme;
    final classes =
        <_ScheduledClass>[
          for (final course in store.activeCourses)
            for (final session in course.sessions)
              if (session.day == _day) _ScheduledClass(course, session),
        ]..sort(
          (a, b) =>
              _minutes(a.session.start).compareTo(_minutes(b.session.start)),
        );
    final conflicts = <String>{};
    for (var a = 0; a < classes.length; a++) {
      for (var b = a + 1; b < classes.length; b++) {
        if (classes[a].overlaps(classes[b])) {
          conflicts.add('${classes[a].course.id}:${classes[a].session.id}');
          conflicts.add('${classes[b].course.id}:${classes[b].session.id}');
        }
      }
    }
    final now = DateTime.now();
    final isToday = _day == _dayIndex(now);
    final currentMinutes = now.hour * 60 + now.minute;
    var timelineAdded = false;
    final cards = <Widget>[];
    for (final item in classes) {
      if (isToday &&
          !timelineAdded &&
          _minutes(item.session.start) > currentMinutes) {
        cards.add(_CurrentTimeLine(now: now));
        timelineAdded = true;
      }
      cards.add(
        _ClassCard(
          item: item,
          conflict: conflicts.contains('${item.course.id}:${item.session.id}'),
          active:
              isToday &&
              _minutes(item.session.start) <= currentMinutes &&
              currentMinutes < _minutes(item.session.end),
        ),
      );
      cards.add(const SizedBox(height: 12));
    }
    if (isToday && classes.isNotEmpty && !timelineAdded) {
      cards.add(_CurrentTimeLine(now: now));
    }
    return CampusPage(
      title: context.tr('برنامه هفتگی', 'Weekly schedule'),
      subtitle:
          store.activeSemester?.title ??
          context.tr('نیم‌سال فعالی وجود ندارد', 'No active semester'),
      actions: [
        IconButton(
          onPressed: () => showCourseEditor(context),
          tooltip: context.tr('افزودن درس و جلسه', 'Add a course and meeting'),
          icon: const Icon(Icons.add, size: 21),
        ),
        IconButton(
          onPressed: () => setState(() => _day = _dayIndex(DateTime.now())),
          tooltip: context.tr('امروز', 'Today'),
          icon: const Icon(Icons.today_outlined, size: 21),
        ),
      ],
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          Row(
            children: List.generate(7, (index) {
              final selected = index == _day;
              final name = context.english
                  ? _englishDays[index].substring(0, 3)
                  : const [
                      'شنبه',
                      '۱شنبه',
                      '۲شنبه',
                      '۳شنبه',
                      '۴شنبه',
                      '۵شنبه',
                      'جمعه',
                    ][index];
              return Expanded(
                child: Padding(
                  padding: EdgeInsetsDirectional.only(end: index == 6 ? 0 : 5),
                  child: Semantics(
                    selected: selected,
                    label: context.english
                        ? _englishDays[index]
                        : persianDays[index],
                    child: InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () => setState(() => _day = index),
                      child: Container(
                        height: 44,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: selected
                              ? colors.primaryContainer
                              : colors.surface,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: selected
                                ? colors.primary
                                : colors.outlineVariant,
                          ),
                        ),
                        child: Text(
                          name,
                          maxLines: 1,
                          style: TextStyle(
                            fontSize: 11,
                            color: selected
                                ? colors.primary
                                : index == 6
                                ? colors.error
                                : colors.onSurfaceVariant,
                            fontWeight: selected
                                ? FontWeight.bold
                                : FontWeight.normal,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 16),
          if (conflicts.isNotEmpty) ...[
            CampusCard(
              color: colors.errorContainer.withValues(alpha: .5),
              child: Row(
                children: [
                  Icon(
                    Icons.warning_amber_rounded,
                    color: colors.error,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      context.tr(
                        'زمان بعضی کلاس‌ها تداخل دارد. برای اصلاح، جزئیات درس را باز کنید.',
                        'Some classes overlap. Open a course to edit its sessions.',
                      ),
                      style: TextStyle(fontSize: 12, color: colors.error),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
          if (classes.isEmpty)
            EmptyState(
              icon: Icons.event_available_outlined,
              title: context.tr(
                'برای این روز کلاسی ندارید',
                'No classes on this day',
              ),
              message: context.tr(
                'از بخش درس‌ها، ساعت و روز تشکیل کلاس را ثبت کنید.',
                'Add meeting times in your course details.',
              ),
              action: store.activeCourses.isEmpty
                  ? TextButton.icon(
                      onPressed: () => showCourseEditor(context),
                      icon: const Icon(Icons.add, size: 18),
                      label: Text(context.tr('افزودن درس', 'Add course')),
                    )
                  : TextButton.icon(
                      onPressed: () =>
                          _chooseCourse(context, store.activeCourses),
                      icon: const Icon(Icons.edit_calendar_outlined, size: 18),
                      label: Text(
                        context.tr('مدیریت جلسات', 'Manage sessions'),
                      ),
                    ),
            )
          else
            ...cards,
          if (classes.isNotEmpty) ...[
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: () => _chooseCourse(context, store.activeCourses),
              icon: const Icon(Icons.edit_calendar_outlined, size: 18),
              label: Text(
                context.tr('مدیریت جلسات درس‌ها', 'Manage course sessions'),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _chooseCourse(BuildContext context, List<Course> courses) async {
    final selected = await showModalBottomSheet<Course>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: Text(
                context.tr('درس را انتخاب کنید', 'Choose a course'),
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            for (final course in courses)
              ListTile(
                leading: Icon(
                  Icons.menu_book_outlined,
                  color: _courseColor(context, course),
                ),
                title: Text(course.title),
                subtitle: Text(course.instructor),
                onTap: () => Navigator.pop(sheetContext, course),
              ),
          ],
        ),
      ),
    );
    if (!context.mounted || selected == null) return;
    showCourseEditor(context, course: selected);
  }
}

class _CurrentTimeLine extends StatelessWidget {
  final DateTime now;
  const _CurrentTimeLine({required this.now});

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    return Padding(
      padding: const EdgeInsets.only(top: 2, bottom: 14),
      child: Row(
        children: [
          Text(
            '${context.tr('زمان جاری', 'Now')} ${_time(context, now)}',
            style: TextStyle(fontSize: 10, color: color),
          ),
          const SizedBox(width: 8),
          Container(
            width: 5,
            height: 5,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          Expanded(child: Divider(color: color, thickness: 1)),
        ],
      ),
    );
  }
}

class _ClassCard extends StatelessWidget {
  final _ScheduledClass item;
  final bool conflict, active;
  const _ClassCard({
    required this.item,
    required this.conflict,
    required this.active,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final color = _courseColor(context, item.course);
    final room = item.session.room.isEmpty
        ? item.course.room
        : item.session.room;
    return CampusCard(
      color: active ? colors.primaryContainer.withValues(alpha: .42) : null,
      onTap: () => openPage(context, CourseDetailsPage(course: item.course)),
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
      child: IntrinsicHeight(
        child: Row(
          children: [
            Container(
              width: 5,
              constraints: const BoxConstraints(minHeight: 56),
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.course.title,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    [
                      room,
                      item.course.instructor,
                    ].where((s) => s.isNotEmpty).join(' • '),
                    style: TextStyle(
                      fontSize: 11,
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  if (conflict) ...[
                    const SizedBox(height: 5),
                    Text(
                      context.tr('تداخل زمانی', 'Time conflict'),
                      style: TextStyle(
                        fontSize: 10,
                        color: colors.error,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ] else if (active) ...[
                    const SizedBox(height: 5),
                    Text(
                      context.tr('کلاس در حال برگزاری', 'In progress'),
                      style: TextStyle(fontSize: 10, color: colors.primary),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 10),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 94),
              child: Text(
                _digits(context, '${item.session.start} - ${item.session.end}'),
                textDirection: TextDirection.ltr,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 11, color: color),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

enum _AgendaKind { session, assignment, project, exam, event }

class _AgendaEntry {
  final String id, title, subtitle;
  final DateTime date;
  final _AgendaKind kind;
  final Color color;
  final Course? course;
  final VoidCallback onTap;
  const _AgendaEntry({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.date,
    required this.kind,
    required this.color,
    required this.onTap,
    this.course,
  });
}

String _kindLabel(BuildContext context, _AgendaKind kind) => switch (kind) {
  _AgendaKind.session => context.tr('کلاس‌ها', 'Classes'),
  _AgendaKind.assignment => context.tr('تمرین‌ها', 'Assignments'),
  _AgendaKind.project => context.tr('پروژه‌ها', 'Projects'),
  _AgendaKind.exam => context.tr('آزمون‌ها', 'Exams'),
  _AgendaKind.event => context.tr('رویدادها', 'Events'),
};

IconData _kindIcon(_AgendaKind kind) => switch (kind) {
  _AgendaKind.session => Icons.school_outlined,
  _AgendaKind.assignment => Icons.assignment_outlined,
  _AgendaKind.project => Icons.account_tree_outlined,
  _AgendaKind.exam => Icons.quiz_outlined,
  _AgendaKind.event => Icons.event_outlined,
};

class CalendarPage extends StatefulWidget {
  const CalendarPage({super.key});

  @override
  State<CalendarPage> createState() => _CalendarPageState();
}

class _CalendarPageState extends State<CalendarPage> {
  DateTime _selected = _dateOnly(DateTime.now());
  bool _weekly = false;
  _AgendaKind? _category;
  String? _courseId;

  List<_AgendaEntry> _entries(
    BuildContext context,
    DateTime start,
    DateTime end,
  ) {
    final store = context.store;
    final colors = Theme.of(context).colorScheme;
    final courses = {for (final c in store.activeCourses) c.id: c};
    final courseFilter = courses.containsKey(_courseId) ? _courseId : null;
    final entries = <_AgendaEntry>[];
    bool within(DateTime value) =>
        !value.isBefore(start) && value.isBefore(end);
    for (
      var day = start;
      day.isBefore(end);
      day = DateTime(day.year, day.month, day.day + 1)
    ) {
      final semester = store.activeSemester;
      if (semester != null &&
          (day.isBefore(_dateOnly(semester.start)) ||
              day.isAfter(_dateOnly(semester.end)))) {
        continue;
      }
      for (final course in courses.values) {
        for (final session in course.sessions.where(
          (s) => s.day == _dayIndex(day),
        )) {
          final minutes = _minutes(session.start);
          entries.add(
            _AgendaEntry(
              id: 'session:${session.id}:${day.toIso8601String()}',
              title: '${context.tr('کلاس', 'Class:')} ${course.title}',
              subtitle: [
                session.room.isEmpty ? course.room : session.room,
                course.instructor,
              ].where((s) => s.isNotEmpty).join(' • '),
              date: DateTime(
                day.year,
                day.month,
                day.day,
                minutes ~/ 60,
                minutes % 60,
              ),
              kind: _AgendaKind.session,
              color: _courseColor(context, course),
              course: course,
              onTap: () => openPage(context, CourseDetailsPage(course: course)),
            ),
          );
        }
      }
    }
    for (final assignment in store.assignments) {
      final course = courses[assignment.courseId];
      if (course == null || !within(assignment.effectiveDeadline)) continue;
      entries.add(
        _AgendaEntry(
          id: 'assignment:${assignment.id}',
          title: assignment.title,
          subtitle:
              '${course.title}${assignment.completed ? context.tr(' • انجام‌شده', ' • Completed') : ''}',
          date: assignment.effectiveDeadline,
          kind: _AgendaKind.assignment,
          color: colors.primary,
          course: course,
          onTap: () => openPage(
            context,
            CourseDetailsPage(
              course: course,
              initialTab: 1,
              focusId: assignment.id,
            ),
          ),
        ),
      );
    }
    for (final project in store.projects) {
      final course = courses[project.courseId];
      if (course == null) continue;
      for (final phase in project.phases) {
        if (!within(phase.deadline)) continue;
        entries.add(
          _AgendaEntry(
            id: 'phase:${phase.id}',
            title: '${project.title} • ${phase.title}',
            subtitle: course.title,
            date: phase.deadline,
            kind: _AgendaKind.project,
            color: colors.tertiary,
            course: course,
            onTap: () => openPage(
              context,
              ProjectDetailsPage(project: project, focusPhaseId: phase.id),
            ),
          ),
        );
      }
    }
    for (final exam in store.exams) {
      final course = courses[exam.courseId];
      if (course == null || !within(exam.date)) continue;
      entries.add(
        _AgendaEntry(
          id: 'exam:${exam.id}',
          title: exam.title,
          subtitle: [
            course.title,
            exam.room,
          ].where((s) => s.isNotEmpty).join(' • '),
          date: exam.date,
          kind: _AgendaKind.exam,
          color: colors.error,
          course: course,
          onTap: () => openPage(
            context,
            CourseDetailsPage(course: course, initialTab: 3, focusId: exam.id),
          ),
        ),
      );
    }
    for (final event in store.events) {
      if (!within(event.date)) continue;
      entries.add(
        _AgendaEntry(
          id: 'event:${event.id}',
          title: event.title,
          subtitle: [
            event.category,
            event.location,
          ].where((s) => s.isNotEmpty).join(' • '),
          date: event.date,
          kind: _AgendaKind.event,
          color: colors.secondary,
          onTap: () => openPage(context, EventDetailsPage(event: event)),
        ),
      );
    }
    return entries
        .where(
          (entry) =>
              (_category == null || entry.kind == _category) &&
              (courseFilter == null || entry.course?.id == courseFilter),
        )
        .toList()
      ..sort((a, b) => a.date.compareTo(b.date));
  }

  DateTime _monthStart(bool english) {
    if (english) return DateTime(_selected.year, _selected.month);
    final j = JalaliDate.fromGregorian(_selected);
    return JalaliDate(j.year, j.month, 1).toGregorian();
  }

  void _shift(int direction, bool english) {
    setState(() {
      if (_weekly) {
        _selected = DateTime(
          _selected.year,
          _selected.month,
          _selected.day + direction * 7,
        );
      } else if (english) {
        final next = DateTime(_selected.year, _selected.month + direction);
        final length = DateTime(next.year, next.month + 1, 0).day;
        _selected = DateTime(
          next.year,
          next.month,
          _selected.day.clamp(1, length),
        );
      } else {
        final current = JalaliDate.fromGregorian(_selected);
        var month = current.month + direction;
        var year = current.year;
        if (month < 1) {
          month = 12;
          year--;
        }
        if (month > 12) {
          month = 1;
          year++;
        }
        final day = current.day.clamp(1, JalaliDate.monthLength(year, month));
        _selected = JalaliDate(year, month, day).toGregorian();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final english = context.english;
    final monthStart = _monthStart(english);
    final j = JalaliDate.fromGregorian(_selected);
    final daysInMonth = english
        ? DateTime(_selected.year, _selected.month + 1, 0).day
        : JalaliDate.monthLength(j.year, j.month);
    final weekStart = DateTime(
      _selected.year,
      _selected.month,
      _selected.day - _dayIndex(_selected),
    );
    final firstVisible = _weekly
        ? weekStart
        : DateTime(
            monthStart.year,
            monthStart.month,
            monthStart.day - _dayIndex(monthStart),
          );
    final cellCount = _weekly
        ? 7
        : ((_dayIndex(monthStart) + daysInMonth) / 7).ceil() * 7;
    final afterVisible = DateTime(
      firstVisible.year,
      firstVisible.month,
      firstVisible.day + cellCount,
    );
    final entries = _entries(context, firstVisible, afterVisible);
    final selectedEntries = entries
        .where((entry) => _sameDay(entry.date, _selected))
        .toList();
    final monthTitle = english
        ? '${_englishMonths[_selected.month - 1]} ${_selected.year}'
        : '${j.monthName} ${fa(j.year)}';
    final courses = context.store.activeCourses;
    final validCourseId = courses.any((c) => c.id == _courseId)
        ? _courseId
        : null;

    return CampusPage(
      title: context.tr('تقویم دانشگاهی', 'Academic calendar'),
      subtitle: monthTitle,
      actions: [
        IconButton(
          tooltip: context.tr('رفتن به امروز', 'Go to today'),
          icon: const Icon(Icons.today_outlined, size: 21),
          onPressed: () =>
              setState(() => _selected = _dateOnly(DateTime.now())),
        ),
      ],
      floatingActionButton: FloatingActionButton(
        heroTag: null,
        tooltip: context.tr('افزودن رویداد', 'Add event'),
        onPressed: () => showEventEditor(context, initialDate: _selected),
        child: const Icon(Icons.add),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
        children: [
          CampusCard(
            padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
            child: Column(
              children: [
                Row(
                  children: [
                    IconButton(
                      tooltip: _weekly
                          ? context.tr('هفته قبل', 'Previous week')
                          : context.tr('ماه قبل', 'Previous month'),
                      onPressed: () => _shift(-1, english),
                      icon: Icon(
                        english ? Icons.chevron_left : Icons.chevron_right,
                        size: 21,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        monthTitle,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: _weekly
                          ? context.tr('هفته بعد', 'Next week')
                          : context.tr('ماه بعد', 'Next month'),
                      onPressed: () => _shift(1, english),
                      icon: Icon(
                        english ? Icons.chevron_right : Icons.chevron_left,
                        size: 21,
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    for (var i = 0; i < 7; i++)
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Text(
                            english
                                ? _englishDays[i].substring(0, 2)
                                : const ['ش', 'ی', 'د', 'س', 'چ', 'پ', 'ج'][i],
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 11,
                              color: i == 6
                                  ? colors.error
                                  : colors.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                for (var row = 0; row < cellCount ~/ 7; row++)
                  Row(
                    children: [
                      for (var column = 0; column < 7; column++)
                        Expanded(
                          child: _CalendarCell(
                            day: DateTime(
                              firstVisible.year,
                              firstVisible.month,
                              firstVisible.day + row * 7 + column,
                            ),
                            selected: _selected,
                            inMonth:
                                _weekly ||
                                (() {
                                  final day = DateTime(
                                    firstVisible.year,
                                    firstVisible.month,
                                    firstVisible.day + row * 7 + column,
                                  );
                                  return english
                                      ? day.month == _selected.month
                                      : JalaliDate.fromGregorian(day).month ==
                                            j.month;
                                })(),
                            entries: entries,
                            onSelect: (date) =>
                                setState(() => _selected = date),
                          ),
                        ),
                    ],
                  ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _ViewToggle(
                      label: context.tr('ماهانه', 'Month'),
                      selected: !_weekly,
                      onTap: () => setState(() => _weekly = false),
                    ),
                    const SizedBox(width: 6),
                    _ViewToggle(
                      label: context.tr('هفتگی', 'Week'),
                      selected: _weekly,
                      onTap: () => setState(() => _weekly = true),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _FilterPill(
                  label: context.tr('همه', 'All'),
                  selected: _category == null,
                  onTap: () => setState(() => _category = null),
                ),
                for (final kind in _AgendaKind.values)
                  _FilterPill(
                    label: _kindLabel(context, kind),
                    selected: _category == kind,
                    onTap: () => setState(
                      () => _category = _category == kind ? null : kind,
                    ),
                  ),
              ],
            ),
          ),
          if (courses.isNotEmpty) ...[
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              initialValue: validCourseId ?? '',
              key: ValueKey('course-filter:$validCourseId:${courses.length}'),
              isExpanded: true,
              decoration: InputDecoration(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                prefixIcon: const Icon(Icons.filter_list, size: 18),
                labelText: context.tr('فیلتر درس', 'Course filter'),
              ),
              style: TextStyle(
                fontFamily: Theme.of(context).textTheme.bodyMedium?.fontFamily,
                fontSize: 12,
                color: colors.onSurface,
              ),
              items: [
                DropdownMenuItem(
                  value: '',
                  child: Text(
                    context.tr(
                      'همه درس‌ها و رویدادها',
                      'All courses and events',
                    ),
                  ),
                ),
                for (final course in courses)
                  DropdownMenuItem(
                    value: course.id,
                    child: Text(course.title, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: (value) =>
                  setState(() => _courseId = value == '' ? null : value),
            ),
          ],
          const SizedBox(height: 18),
          SectionTitle(
            title:
                '${context.tr('رویدادهای', 'Agenda:')} ${_weekday(context, _selected)} ${_date(context, _selected)}',
          ),
          const SizedBox(height: 12),
          if (selectedEntries.isEmpty)
            EmptyState(
              icon: Icons.event_available_outlined,
              title: context.tr(
                'رویدادی برای این روز ثبت نشده',
                'No activities for this day',
              ),
              message: _category != null || _courseId != null
                  ? context.tr(
                      'فیلترها را تغییر دهید یا رویداد تازه‌ای بسازید.',
                      'Change the filters or add a new event.',
                    )
                  : context.tr(
                      'می‌توانید یک رویداد شخصی یا دانشگاهی اضافه کنید.',
                      'Add a personal or university event.',
                    ),
              action: TextButton.icon(
                onPressed: () =>
                    showEventEditor(context, initialDate: _selected),
                icon: const Icon(Icons.add, size: 18),
                label: Text(context.tr('افزودن رویداد', 'Add event')),
              ),
            )
          else
            for (final entry in selectedEntries) ...[
              _AgendaCard(entry: entry),
              const SizedBox(height: 12),
            ],
        ],
      ),
    );
  }
}

class _CalendarCell extends StatelessWidget {
  final DateTime day, selected;
  final bool inMonth;
  final List<_AgendaEntry> entries;
  final ValueChanged<DateTime> onSelect;
  const _CalendarCell({
    required this.day,
    required this.selected,
    required this.inMonth,
    required this.entries,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isSelected = _sameDay(day, selected);
    final isToday = _sameDay(day, DateTime.now());
    final dayEntries = entries.where((entry) => _sameDay(entry.date, day));
    final dotColors = <Color>[];
    for (final entry in dayEntries) {
      if (!dotColors.contains(entry.color)) dotColors.add(entry.color);
      if (dotColors.length == 3) break;
    }
    final dayNumber = context.english
        ? day.day
        : JalaliDate.fromGregorian(day).day;
    return Semantics(
      selected: isSelected,
      label:
          '${_date(context, day)}${isToday ? context.tr('، امروز', ', today') : ''}, ${_digits(context, dayEntries.length)} ${context.tr('فعالیت', 'activities')}',
      child: InkWell(
        onTap: () => onSelect(day),
        borderRadius: BorderRadius.circular(9),
        child: Container(
          height: 44,
          margin: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            color: isSelected ? colors.primary : null,
            borderRadius: BorderRadius.circular(9),
            border: isToday
                ? Border.all(color: colors.primary, width: 1.4)
                : null,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                _digits(context, dayNumber),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: isSelected || isToday
                      ? FontWeight.bold
                      : FontWeight.normal,
                  color: isSelected
                      ? colors.onPrimary
                      : !inMonth
                      ? colors.onSurfaceVariant.withValues(alpha: .42)
                      : _dayIndex(day) == 6
                      ? colors.error
                      : colors.onSurface,
                ),
              ),
              const SizedBox(height: 3),
              SizedBox(
                height: 4,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (final color in dotColors)
                      Container(
                        width: 3.5,
                        height: 3.5,
                        margin: const EdgeInsets.symmetric(horizontal: 1),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isSelected ? colors.onPrimary : color,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ViewToggle extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _ViewToggle({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      selected: selected,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          constraints: const BoxConstraints(minHeight: 32, minWidth: 72),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? colors.primaryContainer : colors.surface,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: selected ? colors.primary : colors.onSurfaceVariant,
              fontWeight: selected ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ),
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _FilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 7),
      child: Semantics(
        selected: selected,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            constraints: const BoxConstraints(minHeight: 32),
            padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 7),
            decoration: BoxDecoration(
              color: selected ? colors.primaryContainer : colors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: selected ? colors.primary : colors.outlineVariant,
              ),
            ),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 10,
                color: selected ? colors.primary : colors.onSurfaceVariant,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AgendaCard extends StatelessWidget {
  final _AgendaEntry entry;
  const _AgendaCard({required this.entry});

  @override
  Widget build(BuildContext context) => CampusCard(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
    onTap: entry.onTap,
    child: IntrinsicHeight(
      child: Row(
        children: [
          Container(
            width: 4,
            constraints: const BoxConstraints(minHeight: 36),
            decoration: BoxDecoration(
              color: entry.color,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.title,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (entry.subtitle.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    entry.subtitle,
                    style: TextStyle(
                      fontSize: 10,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 10),
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                _time(context, entry.date),
                textDirection: TextDirection.ltr,
                style: TextStyle(fontSize: 11, color: entry.color),
              ),
              const SizedBox(height: 4),
              Icon(_kindIcon(entry.kind), size: 14, color: entry.color),
            ],
          ),
        ],
      ),
    ),
  );
}

class EventDetailsPage extends StatelessWidget {
  final CampusEvent event;
  const EventDetailsPage({super.key, required this.event});

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final current = store.events
        .where((item) => item.id == event.id)
        .firstOrNull;
    final colors = Theme.of(context).colorScheme;
    if (current == null) {
      return CampusPage(
        title: context.tr('رویداد', 'Event'),
        back: true,
        body: EmptyState(
          icon: Icons.event_busy_outlined,
          title: context.tr(
            'این رویداد حذف شده است',
            'This event has been deleted',
          ),
        ),
      );
    }
    return CampusPage(
      title: context.tr('جزئیات رویداد', 'Event details'),
      subtitle: current.category,
      back: true,
      actions: [
        IconButton(
          tooltip: context.tr('ویرایش رویداد', 'Edit event'),
          icon: const Icon(Icons.edit_outlined, size: 21),
          onPressed: () => showEventEditor(context, event: current),
        ),
        IconButton(
          tooltip: context.tr('حذف رویداد', 'Delete event'),
          icon: Icon(Icons.delete_outline, size: 21, color: colors.error),
          onPressed: () => _delete(context, current),
        ),
      ],
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          CampusCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: colors.secondary.withValues(alpha: .12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.event_outlined,
                        color: colors.secondary,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        current.title,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Tag(current.category, color: colors.secondary),
                const SizedBox(height: 16),
                _EventInfo(
                  icon: Icons.calendar_month_outlined,
                  title: context.tr('تاریخ', 'Date'),
                  value:
                      '${_weekday(context, current.date)} ${_date(context, current.date)}',
                ),
                _EventInfo(
                  icon: Icons.schedule_outlined,
                  title: context.tr('ساعت', 'Time'),
                  value: _time(context, current.date),
                ),
                _EventInfo(
                  icon: Icons.location_on_outlined,
                  title: context.tr('مکان', 'Location'),
                  value: current.location.isEmpty
                      ? context.tr('ثبت نشده', 'Not specified')
                      : current.location,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          CampusCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.tr('توضیحات رویداد', 'Description'),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  current.description.isEmpty
                      ? context.tr(
                          'توضیحی برای این رویداد ثبت نشده است.',
                          'No description provided.',
                        )
                      : current.description,
                  style: TextStyle(
                    fontSize: 13,
                    color: colors.onSurfaceVariant,
                    height: 1.7,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          CampusCard(
            padding: EdgeInsets.zero,
            child: SwitchListTile(
              value: current.reminder,
              onChanged: (value) {
                current.reminder = value;
                store.save();
              },
              secondary: Icon(Icons.notifications_none, color: colors.primary),
              title: Text(
                context.tr('یادآوری رویداد', 'Event reminder'),
                style: const TextStyle(fontSize: 13),
              ),
              subtitle: Text(
                context.tr(
                  'نمایش در یادآورها و ارسال اعلان در صورت فعال بودن',
                  'Show in reminders and notify if enabled',
                ),
                style: const TextStyle(fontSize: 11),
              ),
            ),
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: () => showEventEditor(context, event: current),
            icon: const Icon(Icons.edit_outlined, size: 18),
            label: Text(context.tr('ویرایش رویداد', 'Edit event')),
          ),
        ],
      ),
    );
  }

  Future<void> _delete(BuildContext context, CampusEvent current) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(context.tr('حذف رویداد؟', 'Delete event?')),
        content: Text(current.title),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(context.tr('انصراف', 'Cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
            ),
            child: Text(context.tr('حذف', 'Delete')),
          ),
        ],
      ),
    );
    if (!context.mounted || confirmed != true) return;
    final store = context.store;
    store.events.removeWhere((item) => item.id == current.id);
    await store.save();
    if (!context.mounted) return;
    Navigator.of(context).pop();
  }
}

class _EventInfo extends StatelessWidget {
  final IconData icon;
  final String title, value;
  const _EventInfo({
    required this.icon,
    required this.title,
    required this.value,
  });

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          icon,
          size: 19,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 10,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 3),
              Text(value, style: const TextStyle(fontSize: 13)),
            ],
          ),
        ),
      ],
    ),
  );
}
