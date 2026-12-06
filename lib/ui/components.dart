import 'package:flutter/material.dart';

import '../data/campus_store.dart';
import '../core/persian_date.dart';

class AppScope extends InheritedNotifier<CampusStore> {
  const AppScope({super.key, required CampusStore store, required super.child})
    : super(notifier: store);
  static CampusStore of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;
}

extension CampusContext on BuildContext {
  CampusStore get store => AppScope.of(this);
  bool get english => store.language == 'en';
  String tr(String persian, String englishText) =>
      english ? englishText : persian;
  String number(Object value) => english ? '$value' : fa(value);
  String decimal(num value, int digits) {
    final formatted = value.toStringAsFixed(digits);
    return english ? formatted : fa(formatted).replaceAll('.', '٫');
  }

  String get gpaText {
    final value = store.gpa;
    return value == null ? tr('ثبت نشده', 'Not set') : decimal(value, 2);
  }

  String timeRange(String start, String end) =>
      tr('از ${number(start)} تا ${number(end)}', '$start – $end');

  String details(Iterable<String> parts) => parts
      .where((part) => part.isNotEmpty)
      .map((part) => '\u2068$part\u2069')
      .join(' • ');

  String dateText(DateTime date) =>
      english ? '${date.year}/${date.month}/${date.day}' : dateLabel(date);
}

void openPage(BuildContext context, Widget page) =>
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
void showNotice(BuildContext context, String message) =>
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));

class CampusPage extends StatelessWidget {
  const CampusPage({
    super.key,
    required this.title,
    this.subtitle,
    required this.body,
    this.actions,
    this.back = false,
    this.floatingActionButton,
  });
  final String title;
  final String? subtitle;
  final Widget body;
  final List<Widget>? actions;
  final bool back;
  final Widget? floatingActionButton;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      automaticallyImplyLeading: back,
      titleSpacing: back ? 0 : 16,
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.titleMedium,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 3),
            Text(
              subtitle!,
              style: Theme.of(context).textTheme.bodySmall,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ],
      ),
      actions: actions,
    ),
    body: body,
    floatingActionButton: floatingActionButton,
  );
}

class CampusCard extends StatelessWidget {
  const CampusCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.color,
    this.onTap,
  });
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => Material(
    color: color ?? Theme.of(context).colorScheme.surface,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
      side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
    ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(padding: padding, child: child),
    ),
  );
}

class SectionTitle extends StatelessWidget {
  const SectionTitle({
    super.key,
    required this.title,
    this.action,
    this.onAction,
  });
  final String title;
  final String? action;
  final VoidCallback? onAction;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 12),
    child: Row(
      children: [
        Expanded(
          child: Text(title, style: Theme.of(context).textTheme.titleSmall),
        ),
        if (action != null)
          TextButton(
            onPressed: onAction,
            style: TextButton.styleFrom(
              minimumSize: const Size(32, 32),
              padding: const EdgeInsets.symmetric(horizontal: 4),
            ),
            child: Text(action!, style: const TextStyle(fontSize: 11)),
          ),
      ],
    ),
  );
}

class Tag extends StatelessWidget {
  const Tag(this.text, {super.key, this.color});
  final String text;
  final Color? color;
  @override
  Widget build(BuildContext context) {
    final c = color ?? Theme.of(context).colorScheme.primary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: c.withValues(alpha: .1),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(text, style: TextStyle(fontSize: 11, color: c)),
    );
  }
}

/// Waits for overlay teardown so form owners may safely dispose controllers.
Future<T?> showCampusDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = true,
}) async {
  final route = DialogRoute<T>(
    context: context,
    builder: builder,
    barrierDismissible: barrierDismissible,
  );
  final result = await Navigator.of(context).push(route);
  await route.completed;
  return result;
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.action,
  });
  final IconData icon;
  final String title;
  final String? message;
  final Widget? action;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 44),
    child: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primaryContainer,
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              size: 38,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
          const SizedBox(height: 18),
          Text(
            title,
            style: Theme.of(context).textTheme.titleMedium,
            textAlign: TextAlign.center,
          ),
          if (message != null) ...[
            const SizedBox(height: 8),
            Text(
              message!,
              style: Theme.of(context).textTheme.bodySmall,
              textAlign: TextAlign.center,
            ),
          ],
          if (action != null) ...[const SizedBox(height: 18), action!],
        ],
      ),
    ),
  );
}

Future<bool> confirmAction(
  BuildContext context,
  String title,
  String message,
) async =>
    await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(context.tr('انصراف', 'Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(context.tr('تأیید', 'Confirm')),
          ),
        ],
      ),
    ) ??
    false;

Future<DateTime?> pickCampusDateTime(
  BuildContext context, {
  DateTime? initial,
}) async {
  final now = initial ?? DateTime.now();
  final date = context.english
      ? await showDatePicker(
          context: context,
          initialDate: now,
          firstDate: DateTime(2000),
          lastDate: DateTime(2100),
        )
      : await showDialog<DateTime>(
          context: context,
          builder: (_) => _JalaliPicker(initial: now),
        );
  if (date == null || !context.mounted) return null;
  final time = await pickCampusTime(context, TimeOfDay.fromDateTime(now));
  if (time == null) return null;
  return DateTime(date.year, date.month, date.day, time.hour, time.minute);
}

Future<TimeOfDay?> pickCampusTime(
  BuildContext context,
  TimeOfDay initial,
) async {
  final form = GlobalKey<FormState>();
  int? hour;
  int? minute;
  String? validate(String? text, int limit, void Function(int) set) {
    final value = int.tryParse(
      (text ?? '').trim().replaceAllMapped(
        RegExp('[۰-۹٠-٩]'),
        (match) => ('۰۱۲۳۴۵۶۷۸۹٠١٢٣٤٥٦٧٨٩'.indexOf(match[0]!) % 10).toString(),
      ),
    );
    if (value == null || value < 0 || value > limit) {
      return context.tr('نامعتبر', 'Invalid');
    }
    set(value);
    return null;
  }

  return showCampusDialog<TimeOfDay>(
    context: context,
    builder: (dialog) => AlertDialog(
      title: Text(context.tr('انتخاب زمان', 'Select time')),
      scrollable: true,
      content: Form(
        key: form,
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Row(
            children: [
              Expanded(
                child: TextFormField(
                  initialValue: context.number(
                    initial.hour.toString().padLeft(2, '0'),
                  ),
                  decoration: InputDecoration(
                    labelText: context.tr('ساعت', 'Hour'),
                  ),
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.next,
                  validator: (value) => validate(value, 23, (v) => hour = v),
                ),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 8),
                child: Text(':'),
              ),
              Expanded(
                child: TextFormField(
                  initialValue: context.number(
                    initial.minute.toString().padLeft(2, '0'),
                  ),
                  decoration: InputDecoration(
                    labelText: context.tr('دقیقه', 'Minute'),
                  ),
                  keyboardType: TextInputType.number,
                  validator: (value) => validate(value, 59, (v) => minute = v),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialog),
          child: Text(context.tr('انصراف', 'Cancel')),
        ),
        FilledButton(
          onPressed: () {
            if (form.currentState!.validate()) {
              Navigator.pop(dialog, TimeOfDay(hour: hour!, minute: minute!));
            }
          },
          child: Text(context.tr('تأیید', 'Confirm')),
        ),
      ],
    ),
  );
}

class _JalaliPicker extends StatefulWidget {
  const _JalaliPicker({required this.initial});
  final DateTime initial;
  @override
  State<_JalaliPicker> createState() => _JalaliPickerState();
}

class _JalaliPickerState extends State<_JalaliPicker> {
  late JalaliDate selected = JalaliDate.fromGregorian(widget.initial);
  late int year = selected.year;
  late int month = selected.month;
  void move(int step) => setState(() {
    month += step;
    if (month < 1) {
      month = 12;
      year--;
    }
    if (month > 12) {
      month = 1;
      year++;
    }
  });
  @override
  Widget build(BuildContext context) {
    final first = JalaliDate(year, month, 1).toGregorian();
    final offset = (first.weekday + 1) % 7;
    final count = JalaliDate.monthLength(year, month);
    return AlertDialog(
      title: const Text('انتخاب تاریخ'),
      content: SizedBox(
        width: 340,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                IconButton(
                  onPressed: () => move(-1),
                  icon: const Icon(Icons.chevron_right),
                ),
                Expanded(
                  child: Text(
                    '${persianMonths[month - 1]} ${fa(year)}',
                    textAlign: TextAlign.center,
                  ),
                ),
                IconButton(
                  onPressed: () => move(1),
                  icon: const Icon(Icons.chevron_left),
                ),
              ],
            ),
            Row(
              children: [
                for (final d in ['ش', 'ی', 'د', 'س', 'چ', 'پ', 'ج'])
                  Expanded(child: Text(d, textAlign: TextAlign.center)),
              ],
            ),
            const SizedBox(height: 8),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: ((count + offset) / 7).ceil() * 7,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 7,
              ),
              itemBuilder: (ctx, index) {
                final day = index - offset + 1;
                if (day < 1 || day > count) return const SizedBox();
                final active =
                    selected.year == year &&
                    selected.month == month &&
                    selected.day == day;
                return InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () =>
                      setState(() => selected = JalaliDate(year, month, day)),
                  child: Container(
                    alignment: Alignment.center,
                    margin: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: active
                          ? Theme.of(context).colorScheme.primary
                          : null,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      fa(day),
                      style: TextStyle(
                        color: active
                            ? Theme.of(context).colorScheme.onPrimary
                            : null,
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('انصراف'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, selected.toGregorian()),
          child: const Text('انتخاب'),
        ),
      ],
    );
  }
}
