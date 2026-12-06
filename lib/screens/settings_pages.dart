import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/persian_date.dart';
import '../data/campus_store.dart';
import '../data/device_reminders.dart';
import '../data/device_biometrics.dart';
import '../data/backup_files.dart';
import '../data/models.dart';
import '../ui/components.dart';
import 'course_pages.dart';
import 'planning_pages.dart';

String _number(BuildContext context, Object value) =>
    context.english ? value.toString() : fa(value);

String _date(BuildContext context, DateTime value) => context.english
    ? '${value.year}/${value.month.toString().padLeft(2, '0')}/${value.day.toString().padLeft(2, '0')}'
    : dateLabel(value);

String _time(BuildContext context, DateTime value) => context.english
    ? '${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}'
    : timeLabel(value);

class _SettingRow extends StatelessWidget {
  const _SettingRow({
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
  });
  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => CampusCard(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    onTap: onTap,
    child: Row(
      children: [
        Icon(icon, size: 22, color: Theme.of(context).colorScheme.primary),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
              if (subtitle != null) ...[
                const SizedBox(height: 2),
                Text(subtitle!, style: Theme.of(context).textTheme.bodySmall),
              ],
            ],
          ),
        ),
        ?trailing,
        if (onTap != null && trailing == null)
          const Icon(Icons.chevron_right, size: 20),
      ],
    ),
  );
}

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    return CampusPage(
      title: context.tr('پروفایل دانشجو', 'Student profile'),
      subtitle: context.tr('حساب کاربری و تنظیمات', 'Profile and settings'),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          CampusCard(
            onTap: () => _editProfile(context),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: Theme.of(context)
                      .colorScheme
                      .primaryContainer,
                  child: Icon(
                    Icons.person_outline,
                    size: 32,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        store.profileName,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        context.details([
                          store.major,
                          '${context.tr('معدل', 'GPA')}: ${context.gpaText}',
                        ]),
                      ),
                      Text(
                        '${context.tr('شماره دانشجویی', 'Student ID')}: ${_number(context, store.studentId)}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => _editProfile(context),
                  tooltip: context.tr('ویرایش پروفایل', 'Edit profile'),
                  icon: const Icon(Icons.edit_outlined, size: 20),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          CampusCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.palette_outlined,
                      size: 22,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      context.tr('پوسته ظاهری', 'Appearance'),
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                _ThemePicker(),
              ],
            ),
          ),
          const SizedBox(height: 10),
          _SettingRow(
            icon: Icons.school_outlined,
            title: context.tr('مدیریت نیم‌سال‌ها', 'Semesters'),
            subtitle:
                store.activeSemester?.title ??
                context.tr('بدون ترم فعال', 'No active semester'),
            onTap: () => openPage(context, const SemesterPage()),
          ),
          const SizedBox(height: 10),
          _SettingRow(
            icon: Icons.translate,
            title: context.tr('زبان و تقویم', 'Language and calendar'),
            subtitle: context.tr('فارسی • شمسی', 'English • Gregorian'),
            onTap: () => _languageDialog(context),
          ),
          const SizedBox(height: 10),
          _SettingRow(
            icon: Icons.backup_outlined,
            title: context.tr('پشتیبان‌گیری', 'Backup and restore'),
            subtitle: context.tr(
              'پشتیبان و بازیابی اطلاعات',
              'Manage your local data',
            ),
            onTap: () => openPage(context, const DataPage()),
          ),
          const SizedBox(height: 10),
          _SettingRow(
            icon: Icons.notifications_none,
            title: context.tr('یادآورها و اعلان‌ها', 'Reminders'),
            subtitle: context.tr(
              'موعدها و فعالیت‌های پیش رو',
              'Upcoming activities and deadlines',
            ),
            onTap: () => openPage(context, const NotificationsPage()),
          ),
          const SizedBox(height: 20),
          SectionTitle(
            title: context.tr('امنیت و ورود', 'Security and access'),
          ),
          const SizedBox(height: 10),
          _SettingRow(
            icon: Icons.lock_outline,
            title: context.tr('ورود با پین', 'PIN lock'),
            subtitle: context.tr(
              'قفل برنامه با رمز چهاررقمی',
              'Protect app access with a four-digit PIN',
            ),
            trailing: Switch(
              value: store.pinEnabled,
              onChanged: (value) => _configurePin(context, enable: value),
            ),
          ),
          if (store.pinEnabled) ...[
            const SizedBox(height: 10),
            _SettingRow(
              icon: Icons.password,
              title: context.tr('تغییر پین', 'Change PIN'),
              onTap: () => _configurePin(context, enable: true),
            ),
          ],
          const SizedBox(height: 10),
          _SettingRow(
            icon: Icons.fingerprint,
            title: context.tr('ورود با اثر انگشت', 'Fingerprint access'),
            subtitle: context.tr(
              'با پین و بیومتریک ثبت‌شدهٔ گوشی',
              'Requires a PIN and enrolled device biometrics',
            ),
            trailing: Switch(
              value: store.pinEnabled && store.biometricEnabled,
              onChanged: store.pinEnabled
                  ? (value) async {
                      if (value) {
                        if (!await DeviceBiometrics.available()) {
                          if (context.mounted) {
                            showNotice(
                              context,
                              context.tr(
                                'بیومتریک ثبت‌شده و سازگار روی این دستگاه در دسترس نیست.',
                                'No compatible enrolled biometrics are available on this device.',
                              ),
                            );
                          }
                          return;
                        }
                        if (!context.mounted ||
                            !await DeviceBiometrics.authenticate(
                              context.tr(
                                'فعال‌سازی ورود بیومتریک',
                                'Enable biometric access',
                              ),
                              context.tr('انصراف', 'Cancel'),
                            )) {
                          return;
                        }
                      }
                      store.biometricEnabled = value;
                      await store.save();
                    }
                  : null,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            context.tr('کمپس‌لایف • نسخه ۱.۳.۰', 'CampusLife • Version 1.3.0'),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }

  Future<void> _editProfile(BuildContext context) async {
    final store = context.store;
    final name = TextEditingController(text: store.profileName);
    final major = TextEditingController(text: store.major);
    final gpa = TextEditingController(text: store.gpa?.toStringAsFixed(2));
    final form = GlobalKey<FormState>();
    final accepted = await showCampusDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(context.tr('ویرایش پروفایل', 'Edit profile')),
        content: SingleChildScrollView(
          child: Form(
            key: form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: name,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: context.tr('نام و نام خانوادگی', 'Full name'),
                  ),
                  validator: (v) => v == null || v.trim().isEmpty
                      ? context.tr('نام را وارد کنید', 'Enter your name')
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: major,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: context.tr(
                      'رشته و دانشکده',
                      'Major and faculty',
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: gpa,
                  textDirection: TextDirection.ltr,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: context.tr('معدل (۰ تا ۲۰)', 'GPA (0–20)'),
                  ),
                  validator: (v) {
                    final input = _asciiDigits(v ?? '');
                    if (input.isEmpty) return null;
                    final value = double.tryParse(input);
                    return value == null ||
                            !value.isFinite ||
                            value < 0 ||
                            value > 20
                        ? context.tr(
                            'معدل باید بین صفر و بیست باشد',
                            'Enter a GPA between 0 and 20',
                          )
                        : null;
                  },
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(context.tr('انصراف', 'Cancel')),
          ),
          FilledButton(
            onPressed: () {
              if (form.currentState!.validate()) {
                Navigator.pop(dialogContext, true);
              }
            },
            child: Text(context.tr('ذخیره', 'Save')),
          ),
        ],
      ),
    );
    if (accepted == true) {
      store.profileName = name.text.trim();
      store.major = major.text.trim();
      store.gpa = double.tryParse(_asciiDigits(gpa.text));
      await store.save();
    }
    name.dispose();
    major.dispose();
    gpa.dispose();
  }
}

String _asciiDigits(String value) {
  const persian = '۰۱۲۳۴۵۶۷۸۹';
  const arabic = '٠١٢٣٤٥٦٧٨٩';
  var result = value.trim().replaceAll('٫', '.');
  for (var i = 0; i < 10; i++) {
    result = result.replaceAll(persian[i], '$i').replaceAll(arabic[i], '$i');
  }
  return result;
}

class _ThemePicker extends StatelessWidget {
  @override
  Widget build(BuildContext context) => SegmentedButton<ThemeMode>(
    style: const ButtonStyle(visualDensity: VisualDensity.compact),
    showSelectedIcon: false,
    segments: [
      ButtonSegment(
        value: ThemeMode.light,
        icon: const Icon(Icons.light_mode_outlined, size: 17),
        label: Text(context.tr('روشن', 'Light')),
      ),
      ButtonSegment(
        value: ThemeMode.dark,
        icon: const Icon(Icons.dark_mode_outlined, size: 17),
        label: Text(context.tr('تاریک', 'Dark')),
      ),
      ButtonSegment(
        value: ThemeMode.system,
        icon: const Icon(Icons.brightness_auto_outlined, size: 17),
        label: Text(context.tr('سیستم', 'System')),
      ),
    ],
    selected: {context.store.themeMode},
    onSelectionChanged: (values) {
      context.store.themeMode = values.first;
      context.store.save();
    },
  );
}

Future<void> _languageDialog(BuildContext context) => showCampusDialog<void>(
  context: context,
  builder: (dialogContext) => AlertDialog(
    title: Text(context.tr('زبان و تقویم', 'Language and calendar')),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _LanguageTile(
          language: 'fa',
          selected: context.store.language == 'fa',
          onTap: () {
            context.store.language = 'fa';
            context.store.save();
            Navigator.pop(dialogContext);
          },
        ),
        const SizedBox(height: 12),
        _LanguageTile(
          language: 'en',
          selected: context.store.language == 'en',
          onTap: () {
            context.store.language = 'en';
            context.store.save();
            Navigator.pop(dialogContext);
          },
        ),
      ],
    ),
  ),
);

class _LanguageTile extends StatelessWidget {
  const _LanguageTile({
    required this.language,
    required this.selected,
    required this.onTap,
  });
  final String language;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => CampusCard(
    onTap: onTap,
    color: selected ? Theme.of(context).colorScheme.primaryContainer : null,
    child: Row(
      children: [
        Icon(
          selected ? Icons.radio_button_checked : Icons.radio_button_off,
          color: Theme.of(context).colorScheme.primary,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                language == 'fa' ? 'فارسی' : 'English',
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                language == 'fa'
                    ? 'تقویم شمسی • راست‌چین'
                    : 'Gregorian calendar • LTR',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

Future<void> _configurePin(BuildContext context, {required bool enable}) async {
  final store = context.store;
  final current = TextEditingController();
  final pin = TextEditingController();
  final confirm = TextEditingController();
  final form = GlobalKey<FormState>();
  final needsCurrent = store.pinEnabled && store.pin.isNotEmpty;
  final accepted = await showCampusDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(
        enable
            ? context.tr('تنظیم پین', 'Set PIN')
            : context.tr('غیرفعال کردن قفل', 'Disable PIN lock'),
      ),
      content: SingleChildScrollView(
        child: Form(
          key: form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (needsCurrent) ...[
                TextFormField(
                  controller: current,
                  obscureText: true,
                  textDirection: TextDirection.ltr,
                  keyboardType: TextInputType.number,
                  maxLength: 4,
                  decoration: InputDecoration(
                    labelText: context.tr('پین فعلی', 'Current PIN'),
                  ),
                  validator: (v) => _asciiDigits(v ?? '') != store.pin
                      ? context.tr(
                          'پین فعلی نادرست است',
                          'Current PIN is incorrect',
                        )
                      : null,
                ),
                const SizedBox(height: 10),
              ],
              if (enable) ...[
                TextFormField(
                  controller: pin,
                  obscureText: true,
                  textDirection: TextDirection.ltr,
                  keyboardType: TextInputType.number,
                  maxLength: 4,
                  decoration: InputDecoration(
                    labelText: context.tr(
                      'پین جدید چهاررقمی',
                      'New four-digit PIN',
                    ),
                  ),
                  validator: (v) =>
                      !RegExp(r'^\d{4}$').hasMatch(_asciiDigits(v ?? ''))
                      ? context.tr(
                          'چهار رقم وارد کنید',
                          'Enter exactly four digits',
                        )
                      : null,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: confirm,
                  obscureText: true,
                  textDirection: TextDirection.ltr,
                  keyboardType: TextInputType.number,
                  maxLength: 4,
                  decoration: InputDecoration(
                    labelText: context.tr('تکرار پین', 'Confirm PIN'),
                  ),
                  validator: (v) =>
                      _asciiDigits(v ?? '') != _asciiDigits(pin.text)
                      ? context.tr('پین‌ها یکسان نیستند', 'PINs do not match')
                      : null,
                ),
                Text(
                  context.tr(
                    'پین را به خاطر بسپارید؛ بازیابی آنلاین ندارد.',
                    'Remember this PIN; online recovery is unavailable.',
                  ),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ] else
                Text(
                  context.tr(
                    'پس از تأیید پین، برنامه بدون رمز باز می‌شود.',
                    'Confirm your current PIN to turn off the app lock.',
                  ),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: Text(context.tr('انصراف', 'Cancel')),
        ),
        FilledButton(
          onPressed: () {
            if (form.currentState!.validate()) {
              Navigator.pop(dialogContext, true);
            }
          },
          child: Text(context.tr('تأیید', 'Confirm')),
        ),
      ],
    ),
  );
  if (accepted == true) {
    store.pinEnabled = enable;
    if (!enable) store.biometricEnabled = false;
    store.pin = enable ? _asciiDigits(pin.text) : '';
    await store.save();
  }
  current.dispose();
  pin.dispose();
  confirm.dispose();
}

class SemesterPage extends StatelessWidget {
  const SemesterPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final current = store.activeSemester;
    final archived = store.semesters.where((s) => s.archived).toList();
    return CampusPage(
      title: context.tr('مدیریت نیم‌سال‌ها', 'Semester management'),
      subtitle: context.tr('آرشیو و ترم جدید', 'Archive and new semester'),
      back: true,
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (current != null)
            CampusCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          current.title,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      Tag(
                        context.tr('ترم جاری', 'Active'),
                        color: Colors.green,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${_number(context, store.activeCourses.length)} ${context.tr('درس', 'courses')} • '
                    '${_number(context, store.activeCourses.fold<int>(0, (n, c) => n + c.credits))} ${context.tr('واحد', 'credits')}',
                  ),
                  Text(
                    '${_date(context, current.start)} — ${_date(context, current.end)}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () => _endSemester(context, current),
                    icon: const Icon(Icons.inventory_2_outlined, size: 18),
                    label: Text(context.tr('اتمام نیم‌سال', 'End semester')),
                  ),
                ],
              ),
            )
          else
            EmptyState(
              icon: Icons.school_outlined,
              title: context.tr('نیم‌سال فعالی ندارید', 'No active semester'),
              message: context.tr(
                'برای شروع، نیم‌سال جدید ایجاد کنید.',
                'Create a semester to begin.',
              ),
            ),
          const SizedBox(height: 22),
          SectionTitle(
            title: context.tr('ترم‌های پیشین', 'Previous semesters'),
          ),
          const SizedBox(height: 10),
          if (archived.isEmpty)
            Text(
              context.tr(
                'هنوز نیم‌سالی آرشیو نشده است.',
                'No archived semesters yet.',
              ),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          for (final semester in archived) ...[
            CampusCard(
              onTap: () =>
                  openPage(context, _ArchivedSemesterPage(semester: semester)),
              child: Row(
                children: [
                  const Icon(Icons.history_edu_outlined),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          semester.title,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        Text(
                          '${context.tr('معدل', 'GPA')} ${semester.gpa == null ? '—' : context.decimal(semester.gpa!, 2)} • '
                          '${_number(context, semester.credits)} ${context.tr('واحد', 'credits')}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right, size: 20),
                ],
              ),
            ),
            const SizedBox(height: 10),
          ],
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: () => _newSemester(context),
            icon: const Icon(Icons.add),
            label: Text(
              context.tr('ایجاد نیم‌سال جدید', 'Create new semester'),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _endSemester(BuildContext context, Semester semester) async {
    final store = context.store;
    final accepted = await showCampusDialog<bool>(
      context: context,
      builder: (dc) => AlertDialog(
        icon: Icon(
          Icons.inventory_2_outlined,
          size: 40,
          color: Theme.of(context).colorScheme.primary,
        ),
        title: Text(context.tr('اتمام نیم‌سال؟', 'End this semester?')),
        content: Text(
          context.tr(
            'اطلاعات این ترم حذف نمی‌شوند و در آرشیو قابل مشاهده‌اند. فعالیت‌های ناتمام نیز در همین ترم باقی می‌مانند.',
            'Your courses and activities will remain in the archive. Unfinished work stays with this semester.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dc, false),
            child: Text(context.tr('انصراف', 'Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dc, true),
            child: Text(context.tr('آرشیو نیم‌سال', 'Archive semester')),
          ),
        ],
      ),
    );
    if (accepted == true) {
      semester.credits = store.courses
          .where((c) => c.semesterId == semester.id)
          .fold(0, (sum, c) => sum + c.credits);
      semester.gpa = store.gpa;
      semester.archived = true;
      await store.save();
    }
  }

  Future<void> _newSemester(BuildContext context) async {
    final store = context.store;
    final title = TextEditingController();
    var start = DateTime.now();
    var end = start.add(const Duration(days: 120));
    final form = GlobalKey<FormState>();
    final accepted = await showCampusDialog<bool>(
      context: context,
      builder: (dc) => StatefulBuilder(
        builder: (dc, setDialogState) => AlertDialog(
          title: Text(context.tr('نیم‌سال جدید', 'New semester')),
          content: SingleChildScrollView(
            child: Form(
              key: form,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: title,
                    decoration: InputDecoration(
                      labelText: context.tr('عنوان نیم‌سال', 'Semester title'),
                    ),
                    validator: (v) => v == null || v.trim().isEmpty
                        ? context.tr('عنوان را وارد کنید', 'Enter a title')
                        : null,
                  ),
                  const SizedBox(height: 14),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final date = await pickCampusDateTime(dc, initial: start);
                      if (date != null) setDialogState(() => start = date);
                    },
                    icon: const Icon(Icons.calendar_today_outlined, size: 18),
                    label: Text(
                      '${context.tr('شروع', 'Start')}: ${_date(context, start)}',
                    ),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final date = await pickCampusDateTime(dc, initial: end);
                      if (date != null) setDialogState(() => end = date);
                    },
                    icon: const Icon(Icons.event_outlined, size: 18),
                    label: Text(
                      '${context.tr('پایان', 'End')}: ${_date(context, end)}',
                    ),
                  ),
                  if (store.activeSemester != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      context.tr(
                        'با ایجاد ترم جدید، ترم فعلی آرشیو می‌شود. ترم جدید با دروس خالی شروع خواهد شد.',
                        'Creating this semester archives the current one. The new semester starts with no courses.',
                      ),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dc, false),
              child: Text(context.tr('انصراف', 'Cancel')),
            ),
            FilledButton(
              onPressed: () {
                if (!form.currentState!.validate()) return;
                if (!end.isAfter(start)) {
                  showNotice(
                    dc,
                    context.tr(
                      'پایان ترم باید پس از شروع آن باشد.',
                      'End date must follow the start date.',
                    ),
                  );
                  return;
                }
                Navigator.pop(dc, true);
              },
              child: Text(context.tr('ایجاد نیم‌سال', 'Create semester')),
            ),
          ],
        ),
      ),
    );
    if (accepted == true) {
      for (final semester in store.semesters.where((s) => !s.archived)) {
        semester.gpa = store.gpa;
        semester.credits = store.courses
            .where((c) => c.semesterId == semester.id)
            .fold(0, (sum, c) => sum + c.credits);
        semester.archived = true;
      }
      store.semesters.add(
        Semester(id: newId(), title: title.text.trim(), start: start, end: end),
      );
      await store.save();
    }
    title.dispose();
  }
}

class _ArchivedSemesterPage extends StatelessWidget {
  const _ArchivedSemesterPage({required this.semester});
  final Semester semester;
  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final courses = store.courses
        .where((c) => c.semesterId == semester.id)
        .toList();
    return CampusPage(
      title: semester.title,
      subtitle: context.tr('آرشیو • فقط مشاهده', 'Archive • Read only'),
      back: true,
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          CampusCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${_date(context, semester.start)} — ${_date(context, semester.end)}',
                ),
                const SizedBox(height: 8),
                Text(
                  '${context.tr('معدل', 'GPA')}: ${semester.gpa == null ? '—' : context.decimal(semester.gpa!, 2)} • '
                  '${_number(context, semester.credits)} ${context.tr('واحد', 'credits')}',
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (courses.isEmpty)
            EmptyState(
              icon: Icons.menu_book_outlined,
              title: context.tr(
                'درسی در این ترم ثبت نشده است',
                'No courses in this semester',
              ),
            ),
          for (final course in courses) ...[
            CampusCard(
              padding: EdgeInsets.zero,
              child: ExpansionTile(
                leading: Icon(
                  Icons.menu_book_outlined,
                  color: Color(course.colorValue),
                ),
                title: Text(
                  course.title,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text(
                  context.details([
                    course.instructor,
                    '${context.number(course.credits)} ${context.tr('واحد', 'credits')}',
                  ]),
                ),
                childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final assignment in store.assignments.where(
                    (a) => a.courseId == course.id,
                  ))
                    ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(
                        assignment.completed
                            ? Icons.check_circle_outline
                            : Icons.assignment_outlined,
                      ),
                      title: Text(assignment.title),
                      subtitle: Text(
                        _date(context, assignment.effectiveDeadline),
                      ),
                      trailing: Text(
                        '${_number(context, (assignment.progress * 100).round())}%',
                      ),
                    ),
                  for (final project in store.projects.where(
                    (p) => p.courseId == course.id,
                  ))
                    ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.account_tree_outlined),
                      title: Text(project.title),
                      subtitle: Text(
                        '${_number(context, project.phases.length)} ${context.tr('فاز', 'phases')}',
                      ),
                      trailing: Text(
                        '${_number(context, (project.progress * 100).round())}%',
                      ),
                    ),
                  for (final exam in store.exams.where(
                    (e) => e.courseId == course.id,
                  ))
                    ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.quiz_outlined),
                      title: Text(exam.title),
                      subtitle: Text(
                        context.details([_date(context, exam.date), exam.room]),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }
}

class DataPage extends StatelessWidget {
  const DataPage({super.key});
  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final size = context.decimal(
      utf8.encode(store.exportJson()).length / 1024,
      1,
    );
    return CampusPage(
      title: context.tr('مدیریت داده‌ها', 'Data management'),
      subtitle: context.tr('ذخیره‌سازی آفلاین', 'Offline storage'),
      back: true,
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          CampusCard(
            color: Theme.of(context).colorScheme.primaryContainer,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.shield_outlined,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.tr('حریم خصوصی محلی', 'Local privacy'),
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        context.tr(
                          'تمام داده‌ها روی دستگاه شما ذخیره می‌شوند.',
                          'Your data is stored on this device.',
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          CampusCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.tr('وضعیت حافظه', 'Storage usage'),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 12,
                  runSpacing: 4,
                  children: [
                    Text(context.tr('$size کیلوبایت', '$size KB')),
                    Text(
                      context.tr(
                        '${context.number(store.courses.length)} درس',
                        '${store.courses.length} courses',
                      ),
                    ),
                    Text(
                      context.tr(
                        '${context.number(store.assignments.length)} تمرین',
                        '${store.assignments.length} assignments',
                      ),
                    ),
                  ],
                ),
                Text(
                  context.tr(
                    'حجم محاسبه‌شدهٔ داده‌های JSON، شامل ترم‌های آرشیوشده',
                    'JSON data size, including archived semesters',
                  ),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          CampusCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  context.tr('خروجی پشتیبان', 'Export backup'),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 6),
                Text(
                  context.tr(
                    'نسخهٔ کامل داده‌های برنامه را در یک فایل JSON ذخیره کنید.',
                    'Save a complete JSON backup of your app data.',
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: () async {
                    try {
                      final saved = await saveBackupFile(store.exportJson());
                      if (context.mounted && saved) {
                        showNotice(
                          context,
                          context.tr(
                            'فایل پشتیبان ذخیره شد.',
                            'Backup file saved.',
                          ),
                        );
                      }
                    } catch (_) {
                      if (context.mounted) {
                        showNotice(
                          context,
                          context.tr(
                            'ذخیرهٔ فایل انجام نشد؛ از کپی JSON استفاده کنید.',
                            'Could not save file. Use Copy JSON.',
                          ),
                        );
                      }
                    }
                  },
                  icon: const Icon(Icons.save_alt, size: 20),
                  label: Text(context.tr('ذخیرهٔ فایل JSON', 'Save JSON file')),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: () => _export(context),
                  icon: const Icon(Icons.upload_file_outlined, size: 20),
                  label: Text(
                    context.tr('نمایش و کپی JSON', 'View and copy JSON'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          CampusCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  context.tr('بازیابی اطلاعات', 'Restore backup'),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 6),
                Text(
                  context.tr(
                    'متن JSON پشتیبان را وارد کنید. بازیابی، داده‌های فعلی را جایگزین می‌کند.',
                    'Paste backup JSON to restore it. This replaces your current local data.',
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: () async {
                    try {
                      final json = await readBackupFile();
                      if (json == null || !context.mounted) return;
                      if (!await confirmAction(
                        context,
                        context.tr(
                          'بازیابی فایل پشتیبان',
                          'Restore backup file',
                        ),
                        context.tr(
                          'داده‌های فعلی با محتوای این فایل جایگزین شوند؟',
                          'Replace current data with the contents of this file?',
                        ),
                      )) {
                        return;
                      }
                      await store.importJson(json);
                      if (context.mounted) {
                        showNotice(
                          context,
                          context.tr('پشتیبان بازیابی شد.', 'Backup restored.'),
                        );
                      }
                    } catch (_) {
                      if (context.mounted) {
                        showNotice(
                          context,
                          context.tr(
                            'فایل پشتیبان معتبر نیست یا قابل خواندن نیست.',
                            'Backup is invalid or could not be read.',
                          ),
                        );
                      }
                    }
                  },
                  icon: const Icon(Icons.folder_open_outlined, size: 20),
                  label: Text(
                    context.tr('انتخاب فایل JSON', 'Choose JSON file'),
                  ),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: () => _import(context),
                  icon: const Icon(Icons.download_outlined, size: 20),
                  label: Text(
                    context.tr('ورود JSON پشتیبان', 'Import backup JSON'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _export(BuildContext context) async {
    final text = context.store.exportJson();
    await showCampusDialog<void>(
      context: context,
      builder: (dc) => AlertDialog(
        title: Text(context.tr('نسخهٔ پشتیبان JSON', 'JSON backup')),
        content: SizedBox(
          width: 500,
          height: 300,
          child: SingleChildScrollView(
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: SelectableText(
                text,
                style: const TextStyle(fontFamily: 'monospace', fontSize: 11),
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dc),
            child: Text(context.tr('بستن', 'Close')),
          ),
          FilledButton.icon(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: text));
              if (dc.mounted && context.mounted) {
                showNotice(
                  dc,
                  context.tr(
                    'JSON در حافظهٔ موقت کپی شد.',
                    'Backup JSON copied to clipboard.',
                  ),
                );
              }
            },
            icon: const Icon(Icons.copy, size: 18),
            label: Text(context.tr('کپی JSON', 'Copy JSON')),
          ),
        ],
      ),
    );
  }

  Future<void> _import(BuildContext context) async {
    final store = context.store;
    final controller = TextEditingController();
    var loading = false;
    String? error;
    await showCampusDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dc) => StatefulBuilder(
        builder: (dc, setDialogState) => AlertDialog(
          title: Text(context.tr('بازیابی پشتیبان', 'Restore backup')),
          content: SizedBox(
            width: 500,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    context.tr(
                      'این کار داده‌های فعلی را جایگزین می‌کند. ابتدا از آن‌ها پشتیبان بگیرید.',
                      'This replaces your current data. Export a backup first.',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: controller,
                    maxLines: 9,
                    minLines: 6,
                    textDirection: TextDirection.ltr,
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 12,
                    ),
                    decoration: InputDecoration(
                      labelText: 'JSON',
                      errorText: error,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextButton.icon(
                    onPressed: loading
                        ? null
                        : () async {
                            final clipboard = await Clipboard.getData(
                              Clipboard.kTextPlain,
                            );
                            if (dc.mounted) {
                              controller.text = clipboard?.text ?? '';
                            }
                          },
                    icon: const Icon(Icons.content_paste, size: 18),
                    label: Text(
                      context.tr(
                        'چسباندن از حافظهٔ موقت',
                        'Paste from clipboard',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: loading ? null : () => Navigator.pop(dc),
              child: Text(context.tr('انصراف', 'Cancel')),
            ),
            FilledButton(
              onPressed: loading
                  ? null
                  : () async {
                      if (controller.text.trim().isEmpty) {
                        setDialogState(
                          () => error = context.tr(
                            'متن JSON را وارد کنید.',
                            'Paste the backup JSON.',
                          ),
                        );
                        return;
                      }
                      setDialogState(() {
                        loading = true;
                        error = null;
                      });
                      try {
                        await store.importJson(controller.text);
                        if (dc.mounted) Navigator.pop(dc);
                        if (context.mounted) {
                          showNotice(
                            context,
                            context.tr(
                              'پشتیبان با موفقیت بازیابی شد.',
                              'Backup restored successfully.',
                            ),
                          );
                        }
                      } catch (_) {
                        if (dc.mounted) {
                          setDialogState(() {
                            loading = false;
                            error = context.tr(
                              'پشتیبان معتبر CampusLife وارد کنید.',
                              'Enter a valid CampusLife backup.',
                            );
                          });
                        }
                      }
                    },
              child: loading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(
                      context.tr('جایگزینی و بازیابی', 'Replace and restore'),
                    ),
            ),
          ],
        ),
      ),
    );
    controller.dispose();
  }
}

class SearchPage extends StatefulWidget {
  const SearchPage({super.key});
  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final _query = TextEditingController();
  var _category = 'all';
  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final query = _query.text.trim().toLowerCase();
    final courses = store.activeCourses;
    final courseMap = {for (final course in courses) course.id: course};
    final results = <_SearchResult>[];
    bool matches(String text) =>
        query.isEmpty || text.toLowerCase().contains(query);
    for (final course in courses) {
      if (matches('${course.title} ${course.code} ${course.instructor}')) {
        results.add(
          _SearchResult(
            'course',
            course.title,
            context.details([context.number(course.code), course.instructor]),
            Color(course.colorValue),
            () => openPage(context, CourseDetailsPage(course: course)),
          ),
        );
      }
      for (final session in course.sessions) {
        if (query.isNotEmpty &&
            matches('${course.title} ${session.room} ${session.start}')) {
          results.add(
            _SearchResult(
              'course',
              course.title,
              context.details([
                context.tr('جلسه', 'Class'),
                context.timeRange(session.start, session.end),
                session.room,
              ]),
              Color(course.colorValue),
              () => openPage(context, CourseDetailsPage(course: course)),
            ),
          );
        }
      }
    }
    for (final assignment in store.assignments) {
      final course = courseMap[assignment.courseId];
      if (course != null &&
          matches(
            '${assignment.title} ${assignment.description} ${course.title}',
          )) {
        results.add(
          _SearchResult(
            'assignment',
            assignment.title,
            '${course.title} • ${_date(context, assignment.effectiveDeadline)}',
            const Color(0xFFD97706),
            () => openPage(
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
    }
    for (final project in store.projects) {
      final course = courseMap[project.courseId];
      if (course != null &&
          matches(
            '${project.title} ${project.description} ${project.phases.map((p) => p.title).join(' ')} ${course.title}',
          )) {
        results.add(
          _SearchResult(
            'project',
            project.title,
            course.title,
            const Color(0xFF7C3AED),
            () => openPage(context, ProjectDetailsPage(project: project)),
          ),
        );
      }
    }
    for (final exam in store.exams) {
      final course = courseMap[exam.courseId];
      if (course != null &&
          matches('${exam.title} ${exam.topics} ${course.title}')) {
        results.add(
          _SearchResult(
            'exam',
            exam.title,
            '${course.title} • ${_date(context, exam.date)}',
            const Color(0xFFDC2626),
            () => openPage(
              context,
              CourseDetailsPage(
                course: course,
                initialTab: 3,
                focusId: exam.id,
              ),
            ),
          ),
        );
      }
    }
    for (final event in store.events) {
      if (matches('${event.title} ${event.description} ${event.location}')) {
        results.add(
          _SearchResult(
            'event',
            event.title,
            context.details([_date(context, event.date), event.location]),
            const Color(0xFF0D9488),
            () => openPage(context, EventDetailsPage(event: event)),
          ),
        );
      }
    }
    final visible = results
        .where((r) => _category == 'all' || r.type == _category)
        .toList();
    return CampusPage(
      title: context.tr('جستجوی سراسری', 'Search CampusLife'),
      subtitle: context.tr(
        'دروس، تمرین‌ها و رویدادها',
        'Courses, assignments and events',
      ),
      back: true,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: TextField(
              controller: _query,
              onChanged: (_) => setState(() {}),
              autofocus: true,
              decoration: InputDecoration(
                hintText: context.tr(
                  'جستجو در برنامه...',
                  'Search your campus life...',
                ),
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _query.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: context.tr('پاک کردن', 'Clear'),
                        icon: const Icon(Icons.close),
                        onPressed: () => setState(_query.clear),
                      ),
              ),
            ),
          ),
          SizedBox(
            height: 48,
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              scrollDirection: Axis.horizontal,
              children: [
                for (final category in [
                  'all',
                  'course',
                  'assignment',
                  'project',
                  'exam',
                  'event',
                ])
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: ChoiceChip(
                      label: Text(_typeLabel(context, category)),
                      selected: _category == category,
                      showCheckmark: false,
                      onSelected: (_) => setState(() => _category = category),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: visible.isEmpty
                ? EmptyState(
                    icon: Icons.search_off,
                    title: context.tr('نتیجه‌ای پیدا نشد', 'No results found'),
                    message: context.tr(
                      'عبارت یا دسته‌بندی دیگری را امتحان کنید.',
                      'Try another query or category.',
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: visible.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final result = visible[index];
                      return CampusCard(
                        onTap: result.onTap,
                        child: Row(
                          children: [
                            Tag(
                              _typeLabel(context, result.type),
                              color: result.color,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    result.title,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    result.subtitle,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall,
                                  ),
                                ],
                              ),
                            ),
                            const Icon(Icons.chevron_right, size: 18),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

String _typeLabel(BuildContext context, String type) => switch (type) {
  'course' => context.tr('دروس', 'Courses'),
  'assignment' => context.tr('تمرین‌ها', 'Assignments'),
  'project' => context.tr('پروژه‌ها', 'Projects'),
  'exam' => context.tr('آزمون‌ها', 'Exams'),
  'event' => context.tr('رویدادها', 'Events'),
  _ => context.tr('همه', 'All'),
};

class _SearchResult {
  const _SearchResult(
    this.type,
    this.title,
    this.subtitle,
    this.color,
    this.onTap,
  );
  final String type, title, subtitle;
  final Color color;
  final VoidCallback onTap;
}

class NotificationsPage extends StatelessWidget {
  const NotificationsPage({super.key});
  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final courses = {for (final c in store.activeCourses) c.id: c};
    final reminders = <_Reminder>[];
    final now = DateTime.now();
    for (final assignment in store.assignments.where((a) => !a.completed)) {
      final course = courses[assignment.courseId];
      if (course == null) continue;
      reminders.add(
        _Reminder(
          assignment.title,
          '${course.title} • ${_date(context, assignment.effectiveDeadline)}',
          assignment.effectiveDeadline,
          Icons.assignment_outlined,
          const Color(0xFFD97706),
          () => openPage(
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
    for (final exam in store.exams.where((e) => !e.date.isBefore(now))) {
      final course = courses[exam.courseId];
      if (course == null) continue;
      reminders.add(
        _Reminder(
          exam.title,
          context.details([course.title, exam.room]),
          exam.date,
          Icons.quiz_outlined,
          const Color(0xFFDC2626),
          () => openPage(
            context,
            CourseDetailsPage(course: course, initialTab: 3, focusId: exam.id),
          ),
        ),
      );
    }
    for (final event in store.events.where(
      (e) => !e.date.isBefore(now) && e.reminder,
    )) {
      reminders.add(
        _Reminder(
          event.title,
          event.location,
          event.date,
          Icons.event_outlined,
          const Color(0xFF0D9488),
          () => openPage(context, EventDetailsPage(event: event)),
        ),
      );
    }
    for (final project in store.projects) {
      final course = courses[project.courseId];
      if (course == null) continue;
      for (final phase in project.phases.where((p) => !p.completed)) {
        reminders.add(
          _Reminder(
            '${project.title}: ${phase.title}',
            course.title,
            phase.deadline,
            Icons.account_tree_outlined,
            const Color(0xFF7C3AED),
            () => openPage(
              context,
              ProjectDetailsPage(project: project, focusPhaseId: phase.id),
            ),
          ),
        );
      }
    }
    for (final course in courses.values) {
      for (final session in course.sessions) {
        final parts = session.start.split(':');
        if (parts.length != 2) continue;
        final hour = int.tryParse(parts[0]);
        final minute = int.tryParse(parts[1]);
        if (hour == null || minute == null) continue;
        final daysAhead = (session.day - (now.weekday + 1) % 7 + 7) % 7;
        var next = DateTime(
          now.year,
          now.month,
          now.day + daysAhead,
          hour,
          minute,
        );
        if (next.isBefore(now)) next = next.add(const Duration(days: 7));
        if (next.difference(now).inHours < 24) {
          reminders.add(
            _Reminder(
              context.tr('کلاس ${course.title}', '${course.title} class'),
              context.details([session.room, _time(context, next)]),
              next,
              Icons.school_outlined,
              Color(course.colorValue),
              () => openPage(context, CourseDetailsPage(course: course)),
            ),
          );
        }
      }
    }
    reminders.sort((a, b) => a.date.compareTo(b.date));
    return CampusPage(
      title: context.tr('یادآورها و اعلان‌ها', 'Reminders'),
      subtitle: context.tr('موعدهای برنامه', 'Your upcoming activities'),
      back: true,
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (DeviceReminders.supported)
            CampusCard(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Column(
                children: [
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    secondary: const Icon(Icons.notifications_active_outlined),
                    title: Text(
                      context.tr('اعلان اندروید', 'Android notifications'),
                    ),
                    value: store.deviceRemindersEnabled,
                    onChanged: (enabled) async {
                      if (enabled &&
                          !await DeviceReminders.requestPermission()) {
                        if (context.mounted) {
                          showNotice(
                            context,
                            context.tr(
                              'برای دریافت اعلان، دسترسی اعلان برنامه را در تنظیمات اندروید فعال کنید.',
                              'Allow this app to send notifications in Android settings.',
                            ),
                          );
                        }
                        return;
                      }
                      store.deviceRemindersEnabled = enabled;
                      await store.save();
                    },
                  ),
                  if (store.deviceRemindersEnabled)
                    DropdownButtonFormField<int>(
                      initialValue: store.reminderMinutes,
                      isExpanded: true,
                      decoration: InputDecoration(
                        labelText: context.tr('زمان یادآوری', 'Reminder time'),
                      ),
                      items: [
                        for (final (minutes, label) in [
                          (0, context.tr('در زمان موعد', 'At due time')),
                          (15, context.tr('۱۵ دقیقه قبل', '15 minutes before')),
                          (30, context.tr('۳۰ دقیقه قبل', '30 minutes before')),
                          (60, context.tr('۱ ساعت قبل', '1 hour before')),
                          (1440, context.tr('۱ روز قبل', '1 day before')),
                        ])
                          DropdownMenuItem(value: minutes, child: Text(label)),
                      ],
                      onChanged: (value) {
                        if (value == null) return;
                        store.reminderMinutes = value;
                        store.save();
                      },
                    ),
                ],
              ),
            ),
          const SizedBox(height: 16),
          if (reminders.isEmpty)
            EmptyState(
              icon: Icons.notifications_none,
              title: context.tr('یادآوری ندارید', 'No reminders'),
              message: context.tr(
                'موعدهای تمرین، پروژه، آزمون و رویداد اینجا نمایش داده می‌شوند.',
                'Assignment, project, exam and event reminders appear here.',
              ),
            ),
          for (final reminder in reminders) ...[
            CampusCard(
              onTap: reminder.onTap,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: reminder.color.withValues(alpha: .1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(reminder.icon, color: reminder.color, size: 22),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          reminder.title,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        Text(
                          reminder.subtitle,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _relativeDate(context, reminder.date, now),
                          style: TextStyle(
                            fontSize: 12,
                            color: reminder.date.isBefore(now)
                                ? Theme.of(context).colorScheme.error
                                : reminder.color,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right, size: 18),
                ],
              ),
            ),
            const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }
}

String _relativeDate(BuildContext context, DateTime date, DateTime now) {
  final difference = date.difference(now);
  if (difference.isNegative) return context.tr('موعد گذشته', 'Overdue');
  if (difference.inMinutes < 60) {
    return context.tr(
      '${fa(difference.inMinutes)} دقیقه مانده',
      'In ${difference.inMinutes} minutes',
    );
  }
  if (difference.inHours < 24) {
    return context.tr(
      '${fa(difference.inHours)} ساعت مانده',
      'In ${difference.inHours} hours',
    );
  }
  return context.tr(
    '${fa(difference.inDays)} روز مانده',
    'In ${difference.inDays} days',
  );
}

class _Reminder {
  const _Reminder(
    this.title,
    this.subtitle,
    this.date,
    this.icon,
    this.color,
    this.onTap,
  );
  final String title, subtitle;
  final DateTime date;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
}

class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key, required this.onFinished});
  final VoidCallback onFinished;
  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  var _step = 0;
  var _finishing = false;
  Future<void> _finish() async {
    if (_finishing) return;
    setState(() => _finishing = true);
    context.store.onboarded = true;
    await context.store.save();
    if (mounted) widget.onFinished();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 500),
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 18),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [0, 1]
                              .map(
                                (i) => Container(
                                  width: i == _step ? 24 : 8,
                                  height: 6,
                                  margin: const EdgeInsets.symmetric(
                                    horizontal: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(6),
                                    color: i == _step
                                        ? Theme.of(context).colorScheme.primary
                                        : Theme.of(context)
                                              .colorScheme
                                              .outlineVariant,
                                  ),
                                ),
                              )
                              .toList(),
                        ),
                      ),
                      if (_step == 0)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 42),
                          child: Column(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(32),
                                child: Image.asset(
                                  'assets/images/campuslife.png',
                                  width: 150,
                                  height: 150,
                                ),
                              ),
                              const SizedBox(height: 30),
                              Text(
                                context.tr('کمپس‌لایف', 'CampusLife'),
                                style: const TextStyle(
                                  fontSize: 28,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                context.tr(
                                  'مدیریت آفلاین زندگی دانشگاهی',
                                  'Your academic life, offline',
                                ),
                                style: TextStyle(
                                  fontSize: 18,
                                  color: Theme.of(context).colorScheme.primary,
                                ),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 18),
                              Text(
                                context.tr(
                                  'کلاس‌ها، تکالیف، پروژه‌ها و امتحانات خود را بدون نیاز به اینترنت مدیریت کنید.',
                                  'Manage your classes, assignments, projects and exams without an internet connection.',
                                ),
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 16,
                                  height: 1.8,
                                ),
                              ),
                            ],
                          ),
                        )
                      else
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 24),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                context.tr(
                                  'زبان و پوسته',
                                  'Language and appearance',
                                ),
                                style: const TextStyle(
                                  fontSize: 25,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                context.tr(
                                  'زبان و ظاهر برنامه را انتخاب کنید.',
                                  'Choose your language and app appearance.',
                                ),
                              ),
                              const SizedBox(height: 24),
                              _LanguageTile(
                                language: 'fa',
                                selected: context.store.language == 'fa',
                                onTap: () {
                                  context.store.language = 'fa';
                                  context.store.save();
                                },
                              ),
                              const SizedBox(height: 12),
                              _LanguageTile(
                                language: 'en',
                                selected: context.store.language == 'en',
                                onTap: () {
                                  context.store.language = 'en';
                                  context.store.save();
                                },
                              ),
                              const SizedBox(height: 24),
                              Text(
                                context.tr('پوسته برنامه', 'App appearance'),
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 12),
                              _ThemePicker(),
                            ],
                          ),
                        ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          FilledButton(
                            onPressed: _finishing
                                ? null
                                : () {
                                    if (_step == 0) {
                                      setState(() => _step = 1);
                                    } else {
                                      _finish();
                                    }
                                  },
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 6),
                              child: _finishing
                                  ? const SizedBox(
                                      height: 20,
                                      width: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : Text(
                                      _step == 0
                                          ? context.tr('شروع', 'Get started')
                                          : context.tr(
                                              'شروع استفاده',
                                              'Start using CampusLife',
                                            ),
                                    ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          TextButton(
                            onPressed: _finishing
                                ? null
                                : _step == 0
                                ? _finish
                                : () => setState(() => _step = 0),
                            child: Text(
                              _step == 0
                                  ? context.tr(
                                      'ورود بدون تنظیمات',
                                      'Skip setup',
                                    )
                                  : context.tr('بازگشت', 'Back'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class LockPage extends StatefulWidget {
  const LockPage({super.key, required this.onUnlocked});
  final VoidCallback onUnlocked;
  @override
  State<LockPage> createState() => _LockPageState();
}

class _LockPageState extends State<LockPage> {
  var _entered = '';
  var _incorrect = false;
  void _press(String digit) {
    if (_entered.length >= 4) return;
    setState(() {
      _incorrect = false;
      _entered += digit;
    });
    if (_entered.length == 4) {
      if (_entered == context.store.pin) {
        widget.onUnlocked();
      } else {
        HapticFeedback.lightImpact();
        setState(() {
          _incorrect = true;
          _entered = '';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    child: Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 340),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: Image.asset(
                      'assets/images/campuslife.png',
                      width: 76,
                      height: 76,
                    ),
                  ),
                  const SizedBox(height: 22),
                  Text(
                    context.tr('ورود به کمپس‌لایف', 'Unlock CampusLife'),
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    context.tr(
                      'پین ۴ رقمی را وارد کنید',
                      'Enter your four-digit PIN',
                    ),
                  ),
                  const SizedBox(height: 24),
                  Directionality(
                    textDirection: TextDirection.ltr,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(
                        4,
                        (i) => Container(
                          margin: const EdgeInsets.symmetric(horizontal: 12),
                          width: 14,
                          height: 14,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: i < _entered.length
                                ? Theme.of(context).colorScheme.primary
                                : null,
                            border: Border.all(
                              color: _incorrect
                                  ? Theme.of(context).colorScheme.error
                                  : Theme.of(context).colorScheme.outline,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(
                    height: 38,
                    child: Center(
                      child: Text(
                        _incorrect
                            ? context.tr(
                                'پین نادرست است؛ دوباره تلاش کنید.',
                                'Incorrect PIN. Try again.',
                              )
                            : '',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
                  ),
                  Directionality(
                    textDirection: TextDirection.ltr,
                    child: GridView.count(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisCount: 3,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 18,
                      childAspectRatio: 1.15,
                      children: [
                        for (var i = 1; i <= 9; i++) _key(context, '$i'),
                        if (context.store.biometricEnabled)
                          IconButton(
                            tooltip: context.tr(
                              'ورود بیومتریک',
                              'Biometric unlock',
                            ),
                            icon: const Icon(Icons.fingerprint),
                            onPressed: () async {
                              final success =
                                  await DeviceBiometrics.authenticate(
                                    context.tr(
                                      'ورود به کمپس‌لایف',
                                      'Unlock CampusLife',
                                    ),
                                    context.tr('ورود با پین', 'Use PIN'),
                                  );
                              if (mounted && success) widget.onUnlocked();
                            },
                          )
                        else
                          const SizedBox.shrink(),
                        _key(context, '0'),
                        IconButton(
                          onPressed: () => setState(() {
                            _incorrect = false;
                            if (_entered.isNotEmpty) {
                              _entered = _entered.substring(
                                0,
                                _entered.length - 1,
                              );
                            }
                          }),
                          tooltip: context.tr('پاک کردن رقم', 'Delete digit'),
                          icon: const Icon(Icons.backspace_outlined),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    context.tr(
                      'برای حفظ حریم خصوصی، بازگشت از صفحهٔ قفل غیرفعال است.',
                      'Enter your PIN to access your local academic data.',
                    ),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );

  Widget _key(BuildContext context, String value) => Semantics(
    label: value,
    button: true,
    child: Padding(
      padding: const EdgeInsets.all(5),
      child: FilledButton.tonal(
        style: FilledButton.styleFrom(
          shape: const CircleBorder(),
          padding: EdgeInsets.zero,
        ),
        onPressed: () => _press(value),
        child: Text(
          _number(context, value),
          style: const TextStyle(fontSize: 28),
        ),
      ),
    ),
  );
}
