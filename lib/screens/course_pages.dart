import 'package:flutter/material.dart';

import '../core/persian_date.dart';
import '../data/models.dart';
import '../ui/components.dart';
import '../ui/editors.dart';
import 'planning_pages.dart';
import 'settings_pages.dart';

class CoursesPage extends StatefulWidget {
  const CoursesPage({super.key});
  @override
  State<CoursesPage> createState() => _CoursesPageState();
}

class _CoursesPageState extends State<CoursesPage> {
  String query = '';
  int filter = 0;
  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final all = store.activeCourses;
    final courses = all.where((c) {
      final searchable = '${c.title} ${c.code} ${c.instructor}'.toLowerCase();
      return searchable.contains(query.toLowerCase()) &&
          (filter != 1 || c.sessions.any((s) => s.day == 0 || s.day == 2)) &&
          (filter != 2 || store.projects.any((p) => p.courseId == c.id));
    }).toList();
    return CampusPage(
      title: context.tr('دروس تحصیلی', 'Courses'),
      subtitle: context.tr(
        '${fa(all.length)} درس • ${fa(all.fold<int>(0, (n, c) => n + c.credits))} واحد',
        '${all.length} courses • ${all.fold<int>(0, (n, c) => n + c.credits)} credits',
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
        children: [
          TextField(
            onChanged: (v) => setState(() => query = v),
            decoration: InputDecoration(
              hintText: context.tr('جستجوی درس...', 'Search courses...'),
              prefixIcon: const Icon(Icons.search, size: 22),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(24),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            children: [
              for (int i = 0; i < 3; i++)
                ChoiceChip(
                  label: Text(
                    [
                      context.tr('همه', 'All'),
                      context.tr('شنبه/دوشنبه', 'Sat / Mon'),
                      context.tr('دارای پروژه', 'With projects'),
                    ][i],
                  ),
                  selected: filter == i,
                  onSelected: (_) => setState(() => filter = i),
                ),
            ],
          ),
          const SizedBox(height: 12),
          for (final c in courses) ...[
            CourseTile(
              course: c,
              onTap: () => openPage(context, CourseDetailsPage(course: c)),
            ),
            const SizedBox(height: 12),
          ],
          if (courses.isEmpty)
            EmptyState(
              icon: Icons.menu_book_outlined,
              title: context.tr(
                query.isEmpty ? 'درسی ثبت نشده' : 'درسی پیدا نشد',
                query.isEmpty ? 'No courses yet' : 'No matching courses',
              ),
              message: context.tr(
                'درس‌ها و برنامهٔ کلاسی خود را اینجا مدیریت کنید.',
                'Manage your courses and weekly sessions here.',
              ),
              action: TextButton.icon(
                onPressed: () => showCourseEditor(context),
                icon: const Icon(Icons.add),
                label: Text(context.tr('افزودن درس', 'Add course')),
              ),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: null,
        tooltip: context.tr('افزودن درس', 'Add course'),
        onPressed: () => showCourseEditor(context),
        child: const Icon(Icons.add),
      ),
    );
  }
}

class CourseTile extends StatelessWidget {
  const CourseTile({super.key, required this.course, this.onTap});
  final Course course;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final c = Color(course.colorValue);
    final count = store.assignments
        .where((a) => a.courseId == course.id)
        .length;
    final projects = store.projects
        .where((p) => p.courseId == course.id)
        .length;
    final days = course.sessions
        .map(
          (s) => context.english
              ? ['Sat', 'Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri'][s.day]
              : persianDays[s.day],
        )
        .toSet()
        .join(context.tr(' و ', ' & '));
    return CampusCard(
      onTap: onTap,
      padding: const EdgeInsets.all(12),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 66),
        child: Row(
          children: [
            Container(
              width: 5,
              height: 66,
              decoration: BoxDecoration(
                color: c,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    course.title,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    context.details([course.instructor, days]),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  Text(
                    context.tr(
                      '${fa(count)} تمرین • ${fa(projects)} پروژه',
                      '$count assignments • $projects projects',
                    ),
                    style: TextStyle(fontSize: 10, color: c),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Tag(
              context.tr(
                '${fa(course.credits)} واحد',
                '${course.credits} credits',
              ),
              color: c,
            ),
          ],
        ),
      ),
    );
  }
}

class CourseDetailsPage extends StatefulWidget {
  const CourseDetailsPage({
    super.key,
    required this.course,
    this.initialTab = 0,
    this.focusId,
  });
  final Course course;
  final int initialTab;
  final String? focusId;
  @override
  State<CourseDetailsPage> createState() => _CourseDetailsPageState();
}

class _CourseDetailsPageState extends State<CourseDetailsPage> {
  late int tab = widget.initialTab;
  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final c = widget.course;
    final archived =
        store.semesters
            .where((s) => s.id == c.semesterId)
            .firstOrNull
            ?.archived ??
        true;
    final assignments =
        store.assignments.where((a) => a.courseId == c.id).toList()
          ..sort((a, b) => a.effectiveDeadline.compareTo(b.effectiveDeadline));
    final projects = store.projects.where((p) => p.courseId == c.id).toList();
    final exams = store.exams.where((e) => e.courseId == c.id).toList()
      ..sort((a, b) => a.date.compareTo(b.date));
    return CampusPage(
      back: true,
      title: c.title,
      subtitle: context.details([
        context.number(c.code),
        if (c.group.isNotEmpty)
          '${context.tr('گروه', 'Group')} ${context.number(c.group)}',
        c.instructor,
      ]),
      actions: [
        if (!archived)
          PopupMenuButton<String>(
            tooltip: context.tr('گزینه‌های درس', 'Course options'),
            onSelected: (value) async {
              if (value == 'edit') {
                await showCourseEditor(context, course: c);
                return;
              }
              if (await confirmAction(
                context,
                context.tr('حذف درس', 'Delete course'),
                context.tr(
                  'درس و همهٔ تمرین‌ها، پروژه‌ها و آزمون‌های آن حذف شوند؟',
                  'Delete this course and its assignments, projects and exams?',
                ),
              )) {
                store.courses.removeWhere((v) => v.id == c.id);
                store.assignments.removeWhere((v) => v.courseId == c.id);
                store.projects.removeWhere((v) => v.courseId == c.id);
                store.exams.removeWhere((v) => v.courseId == c.id);
                store.save();
                if (context.mounted) Navigator.pop(context);
              }
            },
            itemBuilder: (_) => [
              PopupMenuItem(
                value: 'edit',
                child: Text(context.tr('ویرایش درس', 'Edit course')),
              ),
              PopupMenuItem(
                value: 'delete',
                child: Text(context.tr('حذف درس', 'Delete course')),
              ),
            ],
          ),
      ],
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
        children: [
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                for (int i = 0; i < 4; i++)
                  Expanded(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: () => setState(() => tab = i),
                      child: Container(
                        alignment: Alignment.center,
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        decoration: BoxDecoration(
                          color: tab == i
                              ? Theme.of(context).colorScheme.primaryContainer
                              : null,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          [
                            context.tr('نمای کلی', 'Overview'),
                            context.tr('تمرین‌ها', 'Tasks'),
                            context.tr('پروژه‌ها', 'Projects'),
                            context.tr('آزمون‌ها', 'Exams'),
                          ][i],
                          style: TextStyle(
                            fontSize: 11,
                            color: tab == i
                                ? Theme.of(context).colorScheme.primary
                                : null,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (archived) ...[
            Tag(
              context.tr(
                'نیم‌سال آرشیوشده • فقط مشاهده',
                'Archived semester • read only',
              ),
            ),
            const SizedBox(height: 12),
          ],
          if (tab == 0) ...[
            CampusCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    context.tr('اطلاعات درس', 'Course information'),
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 10),
                  Text('${context.tr('استاد', 'Instructor')}: ${c.instructor}'),
                  if (c.room.isNotEmpty)
                    Text('${context.tr('کلاس', 'Room')}: ${c.room}'),
                  Text(
                    '${context.tr('واحد', 'Credits')}: ${context.number(c.credits)}',
                  ),
                  for (final s in c.sessions)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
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
                ],
              ),
            ),
            SectionTitle(
              title: context.tr('فعالیت‌های درس', 'Course activity'),
            ),
            Row(
              children: [
                for (final item in [
                  (assignments.length, context.tr('تمرین', 'Tasks'), 1),
                  (projects.length, context.tr('پروژه', 'Projects'), 2),
                  (exams.length, context.tr('آزمون', 'Exams'), 3),
                ])
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(3),
                      child: CampusCard(
                        onTap: () => setState(() => tab = item.$3),
                        child: Column(
                          children: [
                            Text(
                              context.number(item.$1),
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            Text(
                              item.$2,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            if (assignments.isNotEmpty) ...[
              const SizedBox(height: 12),
              AssignmentCard(assignment: assignments.first, readOnly: archived),
            ],
          ],
          if (tab == 1) ...[
            for (final a in _prioritize(
              assignments,
              (a) => a.id,
              widget.focusId,
            )) ...[
              AssignmentCard(assignment: a, readOnly: archived),
              const SizedBox(height: 12),
            ],
            if (assignments.isEmpty)
              EmptyState(
                icon: Icons.assignment_outlined,
                title: context.tr('تمرینی ثبت نشده', 'No assignments yet'),
              ),
          ],
          if (tab == 2) ...[
            for (final p in projects) ...[
              CampusCard(
                onTap: () => openPage(
                  context,
                  ProjectDetailsPage(project: p, readOnly: archived),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      p.title,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      p.description,
                      style: Theme.of(context).textTheme.bodySmall,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 12),
                    LinearProgressIndicator(
                      value: p.progress,
                      minHeight: 5,
                      borderRadius: BorderRadius.circular(3),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      context.tr(
                        '${fa(p.phases.length)} فاز • ${fa((p.progress * 100).round())}٪ پیشرفت',
                        '${p.phases.length} phases • ${(p.progress * 100).round()}% complete',
                      ),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],
            if (projects.isEmpty)
              EmptyState(
                icon: Icons.account_tree_outlined,
                title: context.tr('پروژه‌ای ثبت نشده', 'No projects yet'),
              ),
          ],
          if (tab == 3) ...[
            for (final e in _prioritize(
              exams,
              (e) => e.id,
              widget.focusId,
            )) ...[
              ExamCard(exam: e, readOnly: archived),
              const SizedBox(height: 12),
            ],
            if (exams.isEmpty)
              EmptyState(
                icon: Icons.school_outlined,
                title: context.tr('آزمونی ثبت نشده', 'No exams yet'),
              ),
          ],
        ],
      ),
      floatingActionButton: archived || tab == 0
          ? null
          : FloatingActionButton(
              heroTag: null,
              tooltip: context.tr('افزودن', 'Add'),
              onPressed: () {
                if (tab == 1) showAssignmentEditor(context, courseId: c.id);
                if (tab == 2) showProjectEditor(context, courseId: c.id);
                if (tab == 3) showExamEditor(context, courseId: c.id);
              },
              child: const Icon(Icons.add),
            ),
    );
  }
}

Iterable<T> _prioritize<T>(
  List<T> items,
  String Function(T) id,
  String? focus,
) sync* {
  if (focus == null) {
    yield* items;
  } else {
    yield* items.where((item) => id(item) == focus);
    yield* items.where((item) => id(item) != focus);
  }
}

class AssignmentCard extends StatelessWidget {
  const AssignmentCard({
    super.key,
    required this.assignment,
    this.readOnly = false,
    this.compact = false,
  });
  final Assignment assignment;
  final bool readOnly, compact;
  @override
  Widget build(BuildContext context) {
    final a = assignment;
    final store = context.store;
    final scheme = Theme.of(context).colorScheme;
    final statusColor = a.completed
        ? const Color(0xFF16A34A)
        : a.status == 'عقب‌افتاده'
        ? scheme.error
        : a.extendedDeadline != null
        ? const Color(0xFFD97706)
        : scheme.primary;
    return CampusCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  a.title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ),
              if (!compact && !readOnly)
                PopupMenuButton<String>(
                  tooltip: context.tr('گزینه‌های تمرین', 'Assignment options'),
                  padding: EdgeInsets.zero,
                  onSelected: (v) async {
                    if (v == 'edit') {
                      showAssignmentEditor(
                        context,
                        courseId: a.courseId,
                        assignment: a,
                      );
                    } else if (await confirmAction(
                      context,
                      context.tr('حذف تمرین', 'Delete assignment'),
                      a.title,
                    )) {
                      store.assignments.remove(a);
                      store.save();
                    }
                  },
                  itemBuilder: (_) => [
                    PopupMenuItem(
                      value: 'edit',
                      child: Text(context.tr('ویرایش', 'Edit')),
                    ),
                    PopupMenuItem(
                      value: 'delete',
                      child: Text(context.tr('حذف', 'Delete')),
                    ),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 5),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 8,
            runSpacing: 6,
            children: [
              Text(
                '${context.tr('مهلت رسمی', 'Due')}: ${context.dateText(a.deadline)}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              Tag(
                a.status == 'تمدیدشده'
                    ? context.tr(
                        'تمدید تا ${dateLabel(a.extendedDeadline!)}',
                        'Extended: ${context.dateText(a.extendedDeadline!)}',
                      )
                    : context.tr(a.status, _statusEnglish(a.status)),
                color: statusColor,
              ),
            ],
          ),
          if (a.extendedDeadline != null && a.status != 'تمدیدشده') ...[
            const SizedBox(height: 6),
            Text(
              '${context.tr('مهلت تمدیدشده', 'Extended deadline')}: ${context.dateText(a.extendedDeadline!)}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
          if (!compact && a.description.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(a.description, style: Theme.of(context).textTheme.bodySmall),
          ],
          if (!compact && a.assignedAt != null)
            Text(
              '${context.tr('تاریخ تعیین تمرین', 'Assigned on')}: ${context.dateText(a.assignedAt!)}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          if (!compact && a.extensionReason.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              '${context.tr('دلیل تمدید', 'Extension reason')}: ${a.extensionReason}',
              style: TextStyle(fontSize: 11, color: statusColor),
            ),
          ],
          const SizedBox(height: 10),
          if (compact) ...[
            Text(
              context.tr(
                'پیشرفت: ${fa(a.checklist.where((q) => q.done).length)} از ${fa(a.checklist.length)}',
                'Progress: ${a.checklist.where((q) => q.done).length}/${a.checklist.length}',
              ),
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 6),
            LinearProgressIndicator(
              value: a.progress,
              minHeight: 5,
              borderRadius: BorderRadius.circular(3),
            ),
          ] else ...[
            Text(
              context.tr(
                'چک‌لیست سؤال‌ها (${fa(a.checklist.where((q) => q.done).length)} از ${fa(a.checklist.length)}):',
                'Question checklist (${a.checklist.where((q) => q.done).length}/${a.checklist.length}):',
              ),
              style: Theme.of(context).textTheme.bodySmall,
            ),
            for (final q in a.checklist)
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                visualDensity: const VisualDensity(vertical: -3),
                controlAffinity: ListTileControlAffinity.leading,
                value: q.done,
                onChanged: readOnly
                    ? null
                    : (v) {
                        q.done = v!;
                        if (!v) a.completed = false;
                        store.save();
                      },
                title: Text(
                  q.title,
                  style: TextStyle(
                    fontSize: 12,
                    decoration: q.done ? TextDecoration.lineThrough : null,
                    color: q.done ? scheme.onSurfaceVariant : null,
                  ),
                ),
              ),
            if (!readOnly) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.spaceBetween,
                children: [
                  OutlinedButton(
                    onPressed: () => showExtensionEditor(context, a),
                    child: Text(context.tr('تمدید مهلت', 'Extend deadline')),
                  ),
                  TextButton.icon(
                    onPressed: () {
                      a.completed = !a.completed;
                      if (a.completed) {
                        for (final q in a.checklist) {
                          q.done = true;
                        }
                      }
                      store.save();
                    },
                    icon: Icon(
                      a.completed ? Icons.undo : Icons.check_circle_outline,
                      size: 18,
                    ),
                    label: Text(
                      context.tr(
                        a.completed ? 'بازگشایی' : 'ثبت انجام‌شده',
                        a.completed ? 'Reopen' : 'Complete',
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ],
      ),
    );
  }

  String _statusEnglish(String value) =>
      {
        'انجام‌شده': 'Completed',
        'عقب‌افتاده': 'Overdue',
        'تمدیدشده': 'Extended',
        'در حال انجام': 'In progress',
        'شروع‌نشده': 'Not started',
      }[value] ??
      value;
}

class ProjectDetailsPage extends StatelessWidget {
  const ProjectDetailsPage({
    super.key,
    required this.project,
    this.readOnly = false,
    this.focusPhaseId,
  });
  final Project project;
  final bool readOnly;
  final String? focusPhaseId;
  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final p = project;
    return CampusPage(
      back: true,
      title: p.title,
      subtitle: context.tr('فازها و کارهای پروژه', 'Project phases and tasks'),
      actions: [
        if (!readOnly)
          PopupMenuButton<String>(
            onSelected: (v) async {
              if (v == 'edit') {
                showProjectEditor(context, courseId: p.courseId, project: p);
              } else if (await confirmAction(
                context,
                context.tr('حذف پروژه', 'Delete project'),
                p.title,
              )) {
                store.projects.remove(p);
                store.save();
                if (context.mounted) Navigator.pop(context);
              }
            },
            itemBuilder: (_) => [
              PopupMenuItem(
                value: 'edit',
                child: Text(context.tr('ویرایش', 'Edit')),
              ),
              PopupMenuItem(
                value: 'delete',
                child: Text(context.tr('حذف', 'Delete')),
              ),
            ],
          ),
      ],
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
        children: [
          CampusCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(p.description),
                const SizedBox(height: 12),
                LinearProgressIndicator(
                  value: p.progress,
                  minHeight: 6,
                  borderRadius: BorderRadius.circular(3),
                ),
                const SizedBox(height: 8),
                Text(
                  '${context.number((p.progress * 100).round())}${context.tr('٪ پیشرفت', '% complete')}',
                ),
              ],
            ),
          ),
          SectionTitle(title: context.tr('فازهای پروژه', 'Project phases')),
          for (final phase in _prioritize(
            p.phases,
            (p) => p.id,
            focusPhaseId,
          )) ...[
            CampusCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          phase.title,
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                      ),
                      if (!readOnly)
                        PopupMenuButton<String>(
                          onSelected: (v) async {
                            if (v == 'edit') {
                              showPhaseEditor(context, p, phase: phase);
                            } else if (await confirmAction(
                              context,
                              context.tr('حذف فاز', 'Delete phase'),
                              phase.title,
                            )) {
                              p.phases.remove(phase);
                              store.save();
                            }
                          },
                          itemBuilder: (_) => [
                            PopupMenuItem(
                              value: 'edit',
                              child: Text(context.tr('ویرایش', 'Edit')),
                            ),
                            PopupMenuItem(
                              value: 'delete',
                              child: Text(context.tr('حذف', 'Delete')),
                            ),
                          ],
                        ),
                    ],
                  ),
                  Text(
                    '${context.tr('مهلت', 'Due')}: ${context.dateText(phase.deadline)}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  if (phase.description.isNotEmpty) Text(phase.description),
                  const SizedBox(height: 8),
                  LinearProgressIndicator(value: phase.progress, minHeight: 4),
                  for (final task in phase.tasks)
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      controlAffinity: ListTileControlAffinity.leading,
                      title: Text(
                        task.title,
                        style: const TextStyle(fontSize: 13),
                      ),
                      value: task.done,
                      onChanged: readOnly
                          ? null
                          : (v) {
                              task.done = v!;
                              if (!v) phase.completed = false;
                              store.save();
                            },
                    ),
                  if (!readOnly)
                    TextButton.icon(
                      onPressed: () {
                        phase.completed = !phase.completed;
                        if (phase.completed) {
                          for (final t in phase.tasks) {
                            t.done = true;
                          }
                        }
                        store.save();
                      },
                      icon: Icon(
                        phase.completed ? Icons.undo : Icons.task_alt,
                        size: 18,
                      ),
                      label: Text(
                        context.tr(
                          phase.completed ? 'بازگشایی فاز' : 'اتمام فاز',
                          phase.completed ? 'Reopen phase' : 'Complete phase',
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
          if (p.phases.isEmpty)
            EmptyState(
              icon: Icons.account_tree_outlined,
              title: context.tr('هنوز فازی اضافه نکرده‌اید', 'No phases yet'),
            ),
        ],
      ),
      floatingActionButton: readOnly
          ? null
          : FloatingActionButton(
              heroTag: null,
              tooltip: context.tr('افزودن فاز', 'Add phase'),
              onPressed: () => showPhaseEditor(context, p),
              child: const Icon(Icons.add),
            ),
    );
  }
}

class ExamCard extends StatelessWidget {
  const ExamCard({super.key, required this.exam, this.readOnly = false});
  final Exam exam;
  final bool readOnly;
  @override
  Widget build(BuildContext context) {
    final e = exam;
    final store = context.store;
    return CampusCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  e.title,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
              Tag(e.type, color: Theme.of(context).colorScheme.tertiary),
              if (!readOnly)
                PopupMenuButton<String>(
                  onSelected: (v) async {
                    if (v == 'edit') {
                      showExamEditor(context, courseId: e.courseId, exam: e);
                    } else if (await confirmAction(
                      context,
                      context.tr('حذف آزمون', 'Delete exam'),
                      e.title,
                    )) {
                      store.exams.remove(e);
                      store.save();
                    }
                  },
                  itemBuilder: (_) => [
                    PopupMenuItem(
                      value: 'edit',
                      child: Text(context.tr('ویرایش', 'Edit')),
                    ),
                    PopupMenuItem(
                      value: 'delete',
                      child: Text(context.tr('حذف', 'Delete')),
                    ),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '${context.dateText(e.date)} • ${context.english ? TimeOfDay.fromDateTime(e.date).format(context) : timeLabel(e.date)}',
          ),
          if (e.room.isNotEmpty || e.seat.isNotEmpty)
            Text(
              context.details([
                e.room,
                if (e.seat.isNotEmpty)
                  '${context.tr('صندلی', 'Seat')} ${context.number(e.seat)}',
              ]),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          if (e.topics.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              context.tr('مباحث آزمون', 'Study topics'),
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            Text(e.topics),
          ],
          if (e.description.isNotEmpty) Text(e.description),
          const SizedBox(height: 12),
          Text(
            context.tr(
              'میزان آمادگی: ${fa((e.preparation * 100).round())}٪',
              'Preparation: ${(e.preparation * 100).round()}%',
            ),
          ),
          StatefulBuilder(
            builder: (context, update) => Slider(
              value: e.preparation,
              min: 0,
              max: 1,
              divisions: 20,
              label: context.number((e.preparation * 100).round()),
              onChanged: readOnly
                  ? null
                  : (v) {
                      update(() => e.preparation = v);
                    },
              onChangeEnd: readOnly ? null : (_) => store.save(),
            ),
          ),
        ],
      ),
    );
  }
}

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key, required this.onTab});
  final ValueChanged<int> onTab;
  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final now = DateTime.now();
    final courses = store.activeCourses;
    final ids = courses.map((c) => c.id).toSet();
    final assignments =
        store.assignments
            .where((a) => ids.contains(a.courseId) && !a.completed)
            .toList()
          ..sort((a, b) => a.effectiveDeadline.compareTo(b.effectiveDeadline));
    final exams =
        store.exams
            .where((e) => ids.contains(e.courseId) && !e.date.isBefore(now))
            .toList()
          ..sort((a, b) => a.date.compareTo(b.date));
    final today = [
      for (final c in courses)
        for (final s in c.sessions)
          if (s.day == (now.weekday + 1) % 7) (c, s),
    ]..sort((a, b) => a.$2.start.compareTo(b.$2.start));
    final nextEvent =
        (store.events.where((event) => !event.date.isBefore(now)).toList()
              ..sort((a, b) => a.date.compareTo(b.date)))
            .firstOrNull;
    return CampusPage(
      title: context.tr(
        'سلام، ${store.profileName}',
        'Hello, ${store.profileName}',
      ),
      subtitle: context.english
          ? '${now.year}/${now.month}/${now.day}'
          : '${weekdayName(now)} ${dateLabel(now)}',
      actions: [
        IconButton(
          tooltip: context.tr('جستجوی سراسری', 'Search'),
          onPressed: () => openPage(context, const SearchPage()),
          icon: const Icon(Icons.search, size: 22),
        ),
        IconButton(
          tooltip: context.tr('یادآورها', 'Reminders'),
          onPressed: () => openPage(context, const NotificationsPage()),
          icon: Icon(
            Icons.notifications_none,
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
        const SizedBox(width: 4),
      ],
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              for (final item in [
                (
                  context.tr('تمرین‌های فعال', 'Active tasks'),
                  context.number(assignments.length),
                  Theme.of(context).colorScheme.tertiary,
                  2,
                ),
                (
                  context.tr('واحدهای جاری', 'Current credits'),
                  context.number(courses.fold<int>(0, (n, c) => n + c.credits)),
                  Theme.of(context).colorScheme.secondary,
                  2,
                ),
                (
                  context.tr('معدل کل', 'Overall GPA'),
                  store.gpa == null ? '—' : context.gpaText,
                  Theme.of(context).colorScheme.primary,
                  4,
                ),
              ])
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: CampusCard(
                      onTap: () => onTab(item.$4),
                      padding: const EdgeInsets.all(10),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 56),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.$1,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              item.$2,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                                color: item.$3,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          SectionTitle(
            title: context.tr('کلاس‌های امروز', 'Today’s classes'),
            action: context.tr('مشاهده برنامه ‹', 'View schedule ›'),
            onAction: () => onTab(1),
          ),
          if (today.isEmpty)
            CampusCard(
              child: Row(
                children: [
                  Icon(
                    Icons.free_breakfast_outlined,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      context.tr('امروز کلاسی ندارید.', 'No classes today.'),
                    ),
                  ),
                ],
              ),
            ),
          for (final pair in today) ...[
            CampusCard(
              onTap: () =>
                  openPage(context, CourseDetailsPage(course: pair.$1)),
              child: Row(
                children: [
                  Container(
                    width: 5,
                    height: 56,
                    decoration: BoxDecoration(
                      color: Color(pair.$1.colorValue),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          pair.$1.title,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        Text(
                          context.details([pair.$2.room, pair.$1.instructor]),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        Text(
                          pair.$1.code,
                          style: TextStyle(
                            fontSize: 10,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Tag(context.number(pair.$2.start)),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
          SectionTitle(
            title: context.tr('مهلت‌ها و تکالیف', 'Upcoming deadlines'),
            action: context.tr('همه تکالیف ‹', 'All tasks ›'),
            onAction: () => openPage(context, const AllAssignmentsPage()),
          ),
          if (assignments.isEmpty)
            CampusCard(
              child: Text(
                context.tr(
                  'همه‌چیز مرتب است؛ تمرین فعالی ندارید.',
                  'All caught up. No active assignments.',
                ),
              ),
            ),
          for (final a in assignments.take(2)) ...[
            InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () {
                final c = courses.where((c) => c.id == a.courseId).firstOrNull;
                if (c != null) {
                  openPage(
                    context,
                    CourseDetailsPage(course: c, initialTab: 1, focusId: a.id),
                  );
                }
              },
              child: AssignmentCard(assignment: a, compact: true),
            ),
            const SizedBox(height: 12),
          ],
          if (exams.isNotEmpty)
            CampusCard(
              color: Theme.of(context).colorScheme.tertiary
                  .withValues(alpha: .07),
              onTap: () {
                final c = courses.firstWhere(
                  (c) => c.id == exams.first.courseId,
                );
                openPage(
                  context,
                  CourseDetailsPage(
                    course: c,
                    initialTab: 3,
                    focusId: exams.first.id,
                  ),
                );
              },
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          exams.first.title,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Theme.of(context).colorScheme.tertiary,
                          ),
                        ),
                        Text(
                          context.details([
                            context.dateText(exams.first.date),
                            exams.first.room,
                          ]),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.star_border,
                    color: Theme.of(context).colorScheme.tertiary,
                  ),
                ],
              ),
            ),
          SectionTitle(
            title: context.tr('رویداد پیش رو', 'Upcoming event'),
            action: context.tr('افزودن رویداد', 'Add event'),
            onAction: () => showEventEditor(context),
          ),
          if (nextEvent != null)
            CampusCard(
              onTap: () =>
                  openPage(context, EventDetailsPage(event: nextEvent)),
              child: Row(
                children: [
                  Icon(
                    Icons.event_outlined,
                    color: Theme.of(context).colorScheme.secondary,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          nextEvent.title,
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                        Text(
                          context.details([
                            context.dateText(nextEvent.date),
                            nextEvent.location,
                          ]),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            )
          else
            Text(
              context.tr(
                'رویدادی برای آینده ثبت نشده است.',
                'No upcoming events.',
              ),
            ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}

class AllAssignmentsPage extends StatelessWidget {
  const AllAssignmentsPage({super.key});
  @override
  Widget build(BuildContext context) {
    final ids = context.store.activeCourses.map((c) => c.id).toSet();
    final list =
        context.store.assignments
            .where((a) => ids.contains(a.courseId))
            .toList()
          ..sort((a, b) => a.effectiveDeadline.compareTo(b.effectiveDeadline));
    return CampusPage(
      back: true,
      title: context.tr('همهٔ تکالیف', 'All assignments'),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          for (final a in list) ...[
            AssignmentCard(assignment: a),
            const SizedBox(height: 12),
          ],
          if (list.isEmpty)
            EmptyState(
              icon: Icons.task_alt,
              title: context.tr('تکلیفی ثبت نشده', 'No assignments yet'),
            ),
        ],
      ),
    );
  }
}
