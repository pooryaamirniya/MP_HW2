import 'package:flutter/material.dart';

import '../core/persian_date.dart';
import '../data/campus_store.dart';
import '../data/models.dart';
import 'components.dart';

List<TaskItem> _checklistDraft(String text, List<TaskItem> previous) {
  final unused = List<TaskItem>.of(previous);
  return text.split('\n').map((s) => s.trim()).where((s) => s.isNotEmpty).map((
    title,
  ) {
    final index = unused.indexWhere((q) => q.title == title);
    return index < 0
        ? TaskItem(id: newId(), title: title)
        : unused.removeAt(index);
  }).toList();
}

/// All editors work on drafts. Cancelling never mutates the stored object.
Future<void> _editor(BuildContext context, String title, Widget child) async {
  final route = ModalBottomSheetRoute<void>(
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (ctx) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(ctx).height * .88,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(title, style: Theme.of(ctx).textTheme.titleLarge),
              const SizedBox(height: 20),
              child,
            ],
          ),
        ),
      ),
    ),
  );
  await Navigator.of(context).push(route);
  // The popped future resolves before the sheet's exit animation is disposed.
  // Wait for teardown before callers release their text controllers.
  await route.completed;
}

Widget _field(
  TextEditingController controller,
  String label, {
  bool required = false,
  int lines = 1,
  TextInputType? keyboard,
}) => Padding(
  padding: const EdgeInsets.only(bottom: 14),
  child: TextFormField(
    controller: controller,
    maxLines: lines,
    keyboardType: keyboard,
    decoration: InputDecoration(labelText: label),
    validator: required
        ? (v) => v == null || v.trim().isEmpty
              ? 'این فیلد الزامی است / Required'
              : null
        : null,
  ),
);

Future<void> showCourseEditor(BuildContext context, {Course? course}) async {
  final store = context.store;
  if (store.activeSemester == null && course == null) {
    showNotice(
      context,
      context.tr('ابتدا یک نیم‌سال ایجاد کنید.', 'Create a semester first.'),
    );
    return;
  }
  final key = GlobalKey<FormState>();
  final title = TextEditingController(text: course?.title);
  final code = TextEditingController(text: course?.code);
  final instructor = TextEditingController(text: course?.instructor);
  final group = TextEditingController(text: course?.group);
  final room = TextEditingController(text: course?.room);
  var credits = course?.credits ?? 3;
  var color = course?.colorValue ?? 0xFF2563EB;
  final sessions =
      course?.sessions.map((s) => ClassSession.fromJson(s.toJson())).toList() ??
      <ClassSession>[];
  await _editor(
    context,
    context.tr(
      course == null ? 'افزودن درس' : 'ویرایش درس',
      course == null ? 'Add course' : 'Edit course',
    ),
    StatefulBuilder(
      builder: (ctx, update) => Form(
        key: key,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _field(
              title,
              context.tr('نام درس', 'Course title'),
              required: true,
            ),
            _field(code, context.tr('کد درس', 'Course code')),
            _field(instructor, context.tr('استاد', 'Instructor')),
            _field(room, context.tr('کلاس', 'Room')),
            _field(group, context.tr('گروه', 'Group')),
            DropdownButtonFormField<int>(
              initialValue: credits,
              decoration: InputDecoration(
                labelText: context.tr('تعداد واحد', 'Credits'),
              ),
              items: [
                for (int i = 0; i <= 6; i++)
                  DropdownMenuItem(value: i, child: Text(context.number(i))),
              ],
              onChanged: (v) => credits = v!,
            ),
            const SizedBox(height: 16),
            Text(context.tr('رنگ درس', 'Course color')),
            const SizedBox(height: 8),
            Wrap(
              spacing: 12,
              children: [
                for (final c in [
                  0xFF2563EB,
                  0xFF0D9488,
                  0xFF7C3AED,
                  0xFFD97706,
                  0xFFDB2777,
                  0xFF475569,
                ])
                  Semantics(
                    label: 'Color ${c.toRadixString(16)}',
                    selected: color == c,
                    button: true,
                    child: InkWell(
                      onTap: () => update(() => color = c),
                      borderRadius: BorderRadius.circular(24),
                      child: CircleAvatar(
                        radius: 20,
                        backgroundColor: Color(c),
                        child: color == c
                            ? const Icon(
                                Icons.check,
                                color: Colors.white,
                                size: 20,
                              )
                            : null,
                      ),
                    ),
                  ),
              ],
            ),
            SectionTitle(
              title: context.tr('جلسه‌های هفتگی', 'Weekly sessions'),
              action: context.tr('افزودن جلسه', 'Add session'),
              onAction: () async {
                final s = await _sessionEditor(ctx);
                if (s != null) update(() => sessions.add(s));
              },
            ),
            for (final s in sessions)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: CampusCard(
                  padding: const EdgeInsets.all(8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          context.details([
                            context.english
                                ? [
                                    'Sat',
                                    'Sun',
                                    'Mon',
                                    'Tue',
                                    'Wed',
                                    'Thu',
                                    'Fri',
                                  ][s.day]
                                : persianDays[s.day],
                            context.timeRange(s.start, s.end),
                            s.room,
                          ]),
                        ),
                      ),
                      IconButton(
                        tooltip: context.tr('ویرایش', 'Edit'),
                        onPressed: () async {
                          final edited = await _sessionEditor(ctx, existing: s);
                          if (edited != null) {
                            update(
                              () => sessions[sessions.indexOf(s)] = edited,
                            );
                          }
                        },
                        icon: const Icon(Icons.edit_outlined, size: 18),
                      ),
                      IconButton(
                        tooltip: context.tr('حذف', 'Delete'),
                        onPressed: () => update(() => sessions.remove(s)),
                        icon: const Icon(Icons.close, size: 18),
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () async {
                if (!key.currentState!.validate()) return;
                final semesterId =
                    course?.semesterId ?? store.activeSemester?.id;
                if (semesterId == null) return;
                final draft = Course(
                  id: course?.id ?? newId(),
                  semesterId: semesterId,
                  title: title.text.trim(),
                  code: code.text.trim(),
                  instructor: instructor.text.trim(),
                  group: group.text.trim(),
                  room: room.text.trim(),
                  credits: credits,
                  colorValue: color,
                  sessions: sessions,
                );
                final conflicts = _sessionConflicts(store, draft);
                if (conflicts.isNotEmpty) {
                  final lines = conflicts
                      .take(4)
                      .map((conflict) {
                        final (own, other, name) = conflict;
                        final day = ctx.english
                            ? [
                                'Sat',
                                'Sun',
                                'Mon',
                                'Tue',
                                'Wed',
                                'Thu',
                                'Fri',
                              ][own.day]
                            : persianDays[own.day];
                        return ctx.details([
                          '$day • $name:',
                          ctx.timeRange(other.start, other.end),
                        ]);
                      })
                      .join('\n');
                  final confirmed = await confirmAction(
                    ctx,
                    ctx.tr('تداخل ساعت کلاس‌ها', 'Class time conflict'),
                    '$lines\n\n${ctx.tr('با وجود تداخل ذخیره شود؟', 'Save the overlapping sessions anyway?')}',
                  );
                  if (!confirmed || !ctx.mounted) return;
                }
                if (course == null) {
                  store.courses.add(draft);
                } else {
                  course.title = draft.title;
                  course.code = draft.code;
                  course.instructor = draft.instructor;
                  course.group = draft.group;
                  course.room = draft.room;
                  course.credits = credits;
                  course.colorValue = color;
                  course.sessions = sessions;
                }
                store.save();
                Navigator.pop(ctx);
              },
              child: Text(context.tr('ذخیره درس', 'Save course')),
            ),
          ],
        ),
      ),
    ),
  );
  for (final c in [title, code, instructor, group, room]) {
    c.dispose();
  }
}

List<(ClassSession, ClassSession, String)> _sessionConflicts(
  CampusStore store,
  Course draft,
) {
  bool overlaps(ClassSession a, ClassSession b) =>
      a.day == b.day &&
      a.start.compareTo(b.end) < 0 &&
      b.start.compareTo(a.end) < 0;
  final others = store.courses.where(
    (course) => course.id != draft.id && course.semesterId == draft.semesterId,
  );
  return [
    for (final (index, session) in draft.sessions.indexed) ...[
      for (final other in draft.sessions.skip(index + 1))
        if (overlaps(session, other)) (session, other, draft.title),
      for (final course in others)
        for (final other in course.sessions)
          if (overlaps(session, other)) (session, other, course.title),
    ],
  ];
}

Future<ClassSession?> _sessionEditor(
  BuildContext context, {
  ClassSession? existing,
}) async {
  var day = existing?.day ?? 0;
  var start = _time(existing?.start ?? '08:00');
  var end = _time(existing?.end ?? '10:00');
  final room = TextEditingController(text: existing?.room);
  String? error;
  final result = await showCampusDialog<ClassSession>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, update) => AlertDialog(
        scrollable: true,
        title: Text(context.tr('زمان کلاس', 'Class session')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<int>(
              initialValue: day,
              items: [
                for (int i = 0; i < 7; i++)
                  DropdownMenuItem(
                    value: i,
                    child: Text(
                      context.english
                          ? [
                              'Saturday',
                              'Sunday',
                              'Monday',
                              'Tuesday',
                              'Wednesday',
                              'Thursday',
                              'Friday',
                            ][i]
                          : persianDays[i],
                    ),
                  ),
              ],
              onChanged: (v) => day = v!,
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(context.tr('شروع', 'Start')),
              trailing: Text(context.number(start.format(ctx))),
              onTap: () async {
                final t = await pickCampusTime(ctx, start);
                if (t != null) update(() => start = t);
              },
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(context.tr('پایان', 'End')),
              trailing: Text(context.number(end.format(ctx))),
              onTap: () async {
                final t = await pickCampusTime(ctx, end);
                if (t != null) update(() => end = t);
              },
            ),
            TextField(
              controller: room,
              decoration: InputDecoration(
                labelText: context.tr('کلاس', 'Room'),
              ),
            ),
            if (error != null)
              Text(
                error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(context.tr('انصراف', 'Cancel')),
          ),
          FilledButton(
            onPressed: () {
              if (end.hour * 60 + end.minute <=
                  start.hour * 60 + start.minute) {
                update(
                  () => error = context.tr(
                    'پایان باید بعد از شروع باشد.',
                    'End must be after start.',
                  ),
                );
                return;
              }
              Navigator.pop(
                ctx,
                ClassSession(
                  id: existing?.id ?? newId(),
                  day: day,
                  start: _formatTime(start),
                  end: _formatTime(end),
                  room: room.text.trim(),
                ),
              );
            },
            child: Text(context.tr('ثبت', 'Save')),
          ),
        ],
      ),
    ),
  );
  room.dispose();
  return result;
}

TimeOfDay _time(String text) {
  final parts = text.split(':');
  return TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1]));
}

String _formatTime(TimeOfDay value) =>
    '${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}';

Future<void> showAssignmentEditor(
  BuildContext context, {
  required String courseId,
  Assignment? assignment,
}) async {
  final store = context.store;
  final key = GlobalKey<FormState>();
  final title = TextEditingController(text: assignment?.title);
  final description = TextEditingController(text: assignment?.description);
  final questions = TextEditingController(
    text: assignment?.checklist.map((q) => q.title).join('\n'),
  );
  var deadline =
      assignment?.deadline ?? DateTime.now().add(const Duration(days: 7));
  var assignedAt = assignment == null ? DateTime.now() : assignment.assignedAt;
  await _editor(
    context,
    context.tr(
      assignment == null ? 'تمرین جدید' : 'ویرایش تمرین',
      assignment == null ? 'New assignment' : 'Edit assignment',
    ),
    StatefulBuilder(
      builder: (ctx, update) => Form(
        key: key,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _field(title, context.tr('عنوان تمرین', 'Title'), required: true),
            _field(description, context.tr('توضیحات', 'Description'), lines: 3),
            _dateField(
              ctx,
              context.tr('تاریخ تعیین تمرین', 'Assigned on'),
              assignedAt ?? deadline,
              (d) => update(() => assignedAt = d),
            ),
            const SizedBox(height: 10),
            _dateField(
              ctx,
              context.tr('مهلت رسمی', 'Original deadline'),
              deadline,
              (d) => update(() => deadline = d),
            ),
            const SizedBox(height: 14),
            _field(
              questions,
              context.tr(
                'چک‌لیست؛ هر سؤال در یک خط',
                'Checklist: one question per line',
              ),
              lines: 4,
            ),
            FilledButton(
              onPressed: () {
                if (!key.currentState!.validate()) return;
                final old = assignment?.checklist ?? <TaskItem>[];
                if (assignedAt?.isAfter(deadline) ?? false) {
                  showNotice(
                    ctx,
                    context.tr(
                      'مهلت باید پس از تعیین تمرین باشد.',
                      'The deadline must follow the assigned date.',
                    ),
                  );
                  return;
                }
                if (assignment?.extendedDeadline != null &&
                    !deadline.isBefore(assignment!.extendedDeadline!)) {
                  showNotice(
                    ctx,
                    context.tr(
                      'مهلت رسمی باید پیش از مهلت تمدیدشده باشد.',
                      'Original deadline must precede the extension.',
                    ),
                  );
                  return;
                }
                final checklist = _checklistDraft(questions.text, old);
                if (assignment == null) {
                  store.assignments.add(
                    Assignment(
                      id: newId(),
                      courseId: courseId,
                      title: title.text.trim(),
                      description: description.text.trim(),
                      deadline: deadline,
                      checklist: checklist,
                      assignedAt: assignedAt,
                    ),
                  );
                } else {
                  assignment.title = title.text.trim();
                  assignment.description = description.text.trim();
                  assignment.deadline = deadline;
                  assignment.assignedAt = assignedAt;
                  assignment.checklist = checklist;
                  if (checklist.any((q) => !q.done)) {
                    assignment.completed = false;
                  }
                }
                store.save();
                Navigator.pop(ctx);
              },
              child: Text(context.tr('ذخیره تمرین', 'Save assignment')),
            ),
          ],
        ),
      ),
    ),
  );
  title.dispose();
  description.dispose();
  questions.dispose();
}

Future<void> showExtensionEditor(
  BuildContext context,
  Assignment assignment,
) async {
  final store = context.store;
  var date = assignment.effectiveDeadline.add(const Duration(days: 3));
  final reason = TextEditingController(text: assignment.extensionReason);
  String? error;
  await _editor(
    context,
    context.tr('تمدید مهلت', 'Extend deadline'),
    StatefulBuilder(
      builder: (ctx, update) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(assignment.title, style: Theme.of(ctx).textTheme.titleSmall),
          const SizedBox(height: 12),
          Text(
            '${context.tr('مهلت رسمی', 'Original deadline')}: ${context.dateText(assignment.deadline)}',
          ),
          const SizedBox(height: 16),
          _dateField(
            ctx,
            context.tr('مهلت جدید', 'New deadline'),
            date,
            (d) => update(() => date = d),
          ),
          const SizedBox(height: 14),
          _field(reason, context.tr('دلیل تمدید', 'Reason'), lines: 3),
          if (error != null)
            Text(
              error!,
              style: TextStyle(color: Theme.of(ctx).colorScheme.error),
            ),
          FilledButton(
            onPressed: () {
              if (!date.isAfter(assignment.effectiveDeadline)) {
                update(
                  () => error = context.tr(
                    'تاریخ جدید باید بعد از مهلت فعلی باشد.',
                    'New date must be after the current deadline.',
                  ),
                );
                return;
              }
              assignment.extendedDeadline = date;
              assignment.extensionReason = reason.text.trim();
              store.save();
              Navigator.pop(ctx);
            },
            child: Text(context.tr('ثبت تمدید', 'Confirm extension')),
          ),
        ],
      ),
    ),
  );
  reason.dispose();
}

Widget _dateField(
  BuildContext context,
  String label,
  DateTime date,
  ValueChanged<DateTime> onChanged,
) => CampusCard(
  onTap: () async {
    final d = await pickCampusDateTime(context, initial: date);
    if (d != null) onChanged(d);
  },
  child: Row(
    children: [
      Icon(
        Icons.calendar_today_outlined,
        size: 20,
        color: Theme.of(context).colorScheme.primary,
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: Theme.of(context).textTheme.bodySmall),
            Text(
              '${context.dateText(date)} • ${context.english ? _formatTime(TimeOfDay.fromDateTime(date)) : timeLabel(date)}',
            ),
          ],
        ),
      ),
      const Icon(Icons.expand_more, size: 18),
    ],
  ),
);

Future<void> showProjectEditor(
  BuildContext context, {
  required String courseId,
  Project? project,
}) async {
  final store = context.store;
  final key = GlobalKey<FormState>();
  final title = TextEditingController(text: project?.title);
  final description = TextEditingController(text: project?.description);
  await _editor(
    context,
    context.tr(
      project == null ? 'پروژه جدید' : 'ویرایش پروژه',
      project == null ? 'New project' : 'Edit project',
    ),
    Form(
      key: key,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _field(
            title,
            context.tr('عنوان پروژه', 'Project title'),
            required: true,
          ),
          _field(description, context.tr('شرح پروژه', 'Description'), lines: 4),
          FilledButton(
            onPressed: () {
              if (!key.currentState!.validate()) return;
              if (project == null) {
                store.projects.add(
                  Project(
                    id: newId(),
                    courseId: courseId,
                    title: title.text.trim(),
                    description: description.text.trim(),
                  ),
                );
              } else {
                project.title = title.text.trim();
                project.description = description.text.trim();
              }
              store.save();
              Navigator.pop(context);
            },
            child: Text(context.tr('ذخیره پروژه', 'Save project')),
          ),
        ],
      ),
    ),
  );
  title.dispose();
  description.dispose();
}

Future<void> showPhaseEditor(
  BuildContext context,
  Project project, {
  ProjectPhase? phase,
}) async {
  final store = context.store;
  final key = GlobalKey<FormState>();
  final title = TextEditingController(text: phase?.title);
  final description = TextEditingController(text: phase?.description);
  final tasks = TextEditingController(
    text: phase?.tasks.map((t) => t.title).join('\n'),
  );
  var deadline =
      phase?.deadline ?? DateTime.now().add(const Duration(days: 14));
  await _editor(
    context,
    context.tr('فاز پروژه', 'Project phase'),
    StatefulBuilder(
      builder: (ctx, update) => Form(
        key: key,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _field(
              title,
              context.tr('عنوان فاز', 'Phase title'),
              required: true,
            ),
            _dateField(
              ctx,
              context.tr('مهلت فاز', 'Phase deadline'),
              deadline,
              (d) => update(() => deadline = d),
            ),
            const SizedBox(height: 14),
            _field(
              tasks,
              context.tr('کارها؛ هر کار در یک خط', 'Tasks: one per line'),
              lines: 4,
            ),
            _field(
              description,
              context.tr('شرح فاز', 'Phase description'),
              lines: 2,
            ),
            FilledButton(
              onPressed: () {
                if (!key.currentState!.validate()) return;
                final items = _checklistDraft(tasks.text, phase?.tasks ?? []);
                if (phase == null) {
                  project.phases.add(
                    ProjectPhase(
                      id: newId(),
                      title: title.text.trim(),
                      deadline: deadline,
                      tasks: items,
                      description: description.text.trim(),
                    ),
                  );
                } else {
                  phase.title = title.text.trim();
                  phase.deadline = deadline;
                  phase.tasks = items;
                  phase.description = description.text.trim();
                  if (items.any((q) => !q.done)) phase.completed = false;
                }
                store.save();
                Navigator.pop(ctx);
              },
              child: Text(context.tr('ذخیره فاز', 'Save phase')),
            ),
          ],
        ),
      ),
    ),
  );
  title.dispose();
  tasks.dispose();
  description.dispose();
}

Future<void> showExamEditor(
  BuildContext context, {
  required String courseId,
  Exam? exam,
}) async {
  final store = context.store;
  final key = GlobalKey<FormState>();
  final title = TextEditingController(text: exam?.title);
  final room = TextEditingController(text: exam?.room);
  final seat = TextEditingController(text: exam?.seat);
  final topics = TextEditingController(text: exam?.topics);
  final description = TextEditingController(text: exam?.description);
  var date = exam?.date ?? DateTime.now().add(const Duration(days: 10));
  var type = exam?.type ?? 'میان‌ترم';
  await _editor(
    context,
    context.tr(
      exam == null ? 'آزمون جدید' : 'ویرایش آزمون',
      exam == null ? 'New exam' : 'Edit exam',
    ),
    StatefulBuilder(
      builder: (ctx, update) => Form(
        key: key,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _field(
              title,
              context.tr('عنوان آزمون', 'Exam title'),
              required: true,
            ),
            DropdownButtonFormField<String>(
              initialValue: type,
              items: [
                for (final t in ['میان‌ترم', 'پایان‌ترم', 'کوییز'])
                  DropdownMenuItem(value: t, child: Text(t)),
              ],
              onChanged: (v) => type = v!,
            ),
            const SizedBox(height: 14),
            _dateField(
              ctx,
              context.tr('زمان آزمون', 'Exam date'),
              date,
              (d) => update(() => date = d),
            ),
            const SizedBox(height: 14),
            _field(room, context.tr('محل آزمون', 'Room')),
            _field(seat, context.tr('شماره صندلی', 'Seat')),
            _field(topics, context.tr('مباحث آزمون', 'Study topics'), lines: 3),
            _field(description, context.tr('توضیحات', 'Description'), lines: 2),
            FilledButton(
              onPressed: () {
                if (!key.currentState!.validate()) return;
                if (exam == null) {
                  store.exams.add(
                    Exam(
                      id: newId(),
                      courseId: courseId,
                      title: title.text.trim(),
                      date: date,
                      type: type,
                      room: room.text.trim(),
                      seat: seat.text.trim(),
                      topics: topics.text.trim(),
                      description: description.text.trim(),
                    ),
                  );
                } else {
                  exam.title = title.text.trim();
                  exam.date = date;
                  exam.type = type;
                  exam.room = room.text.trim();
                  exam.seat = seat.text.trim();
                  exam.topics = topics.text.trim();
                  exam.description = description.text.trim();
                }
                store.save();
                Navigator.pop(ctx);
              },
              child: Text(context.tr('ذخیره آزمون', 'Save exam')),
            ),
          ],
        ),
      ),
    ),
  );
  for (final c in [title, room, seat, topics, description]) {
    c.dispose();
  }
}

Future<void> showEventEditor(
  BuildContext context, {
  CampusEvent? event,
  DateTime? initialDate,
}) async {
  final store = context.store;
  final key = GlobalKey<FormState>();
  final title = TextEditingController(text: event?.title);
  final location = TextEditingController(text: event?.location);
  final description = TextEditingController(text: event?.description);
  var date = event?.date ?? initialDate ?? DateTime.now();
  var category = event?.category ?? 'شخصی';
  var reminder = event?.reminder ?? false;
  await _editor(
    context,
    context.tr(
      event == null ? 'رویداد جدید' : 'ویرایش رویداد',
      event == null ? 'New event' : 'Edit event',
    ),
    StatefulBuilder(
      builder: (ctx, update) => Form(
        key: key,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _field(
              title,
              context.tr('عنوان رویداد', 'Event title'),
              required: true,
            ),
            DropdownButtonFormField<String>(
              initialValue: category,
              decoration: InputDecoration(
                labelText: context.tr('دسته‌بندی', 'Category'),
              ),
              items: [
                for (final c in [
                  'شخصی',
                  'دانشگاهی',
                  'کارگاه',
                  'سمینار',
                  'فرهنگی',
                  'ورزشی',
                  'سایر',
                ])
                  DropdownMenuItem(value: c, child: Text(c)),
              ],
              onChanged: (v) => category = v!,
            ),
            const SizedBox(height: 14),
            _dateField(
              ctx,
              context.tr('تاریخ و ساعت', 'Date and time'),
              date,
              (d) => update(() => date = d),
            ),
            const SizedBox(height: 14),
            _field(location, context.tr('مکان یا پیوند', 'Location or link')),
            _field(description, context.tr('توضیحات', 'Description'), lines: 3),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(context.tr('یادآوری رویداد', 'Event reminder')),
              value: reminder,
              onChanged: (v) => update(() => reminder = v),
            ),
            FilledButton(
              onPressed: () {
                if (!key.currentState!.validate()) return;
                if (event == null) {
                  store.events.add(
                    CampusEvent(
                      id: newId(),
                      title: title.text.trim(),
                      date: date,
                      location: location.text.trim(),
                      description: description.text.trim(),
                      category: category,
                      reminder: reminder,
                    ),
                  );
                } else {
                  event.title = title.text.trim();
                  event.date = date;
                  event.location = location.text.trim();
                  event.description = description.text.trim();
                  event.category = category;
                  event.reminder = reminder;
                }
                store.save();
                Navigator.pop(ctx);
              },
              child: Text(context.tr('ذخیره رویداد', 'Save event')),
            ),
          ],
        ),
      ),
    ),
  );
  title.dispose();
  location.dispose();
  description.dispose();
}
