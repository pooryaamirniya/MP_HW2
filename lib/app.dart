import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/app_theme.dart';
import 'data/campus_store.dart';
import 'screens/course_pages.dart';
import 'screens/planning_pages.dart';
import 'screens/settings_pages.dart';
import 'ui/components.dart';

class CampusLifeApp extends StatelessWidget {
  const CampusLifeApp({super.key, required this.store});
  final CampusStore store;
  @override
  Widget build(BuildContext context) => AppScope(
    store: store,
    child: ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final english = store.language == 'en';
        return MaterialApp(
          title: '401170518',
          debugShowCheckedModeBanner: false,
          theme: campusTheme(Brightness.light, english: english),
          darkTheme: campusTheme(Brightness.dark, english: english),
          themeMode: store.themeMode,
          locale: Locale(english ? 'en' : 'fa'),
          supportedLocales: const [Locale('fa'), Locale('en')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          builder: (context, child) => ColoredBox(
            color: Theme.of(context).scaffoldBackgroundColor,
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: child!,
              ),
            ),
          ),
          home: const _EntryGate(),
        );
      },
    ),
  );
}

class _EntryGate extends StatefulWidget {
  const _EntryGate();
  @override
  State<_EntryGate> createState() => _EntryGateState();
}

class _EntryGateState extends State<_EntryGate> with WidgetsBindingObserver {
  bool unlocked = false;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused && context.store.pinEnabled) {
      Navigator.of(context).popUntil((r) => r.isFirst);
      setState(() => unlocked = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    if (!store.onboarded) {
      return OnboardingPage(onFinished: () => setState(() {}));
    }
    if (store.pinEnabled && !unlocked) {
      return LockPage(onUnlocked: () => setState(() => unlocked = true));
    }
    return const _MainShell();
  }
}

class _MainShell extends StatefulWidget {
  const _MainShell();
  @override
  State<_MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<_MainShell> {
  int index = 0;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final tabs = [
      (Icons.home_outlined, context.tr('خانه', 'Home')),
      (Icons.calendar_today_outlined, context.tr('برنامه', 'Schedule')),
      (Icons.menu_book_outlined, context.tr('دروس', 'Courses')),
      (Icons.date_range_outlined, context.tr('تقویم', 'Calendar')),
      (Icons.person_outline, context.tr('پروفایل', 'Profile')),
    ];
    return Scaffold(
      body: IndexedStack(
        index: index,
        children: [
          DashboardPage(onTab: (v) => setState(() => index = v)),
          const TimetablePage(),
          const CoursesPage(),
          const CalendarPage(),
          const ProfilePage(),
        ],
      ),
      bottomNavigationBar: Material(
        color: colors.surface,
        child: SafeArea(
          top: false,
          child: Container(
            height: 72,
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: colors.outlineVariant)),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
            child: Row(
              children: [
                for (int i = 0; i < tabs.length; i++)
                  Expanded(
                    child: Semantics(
                      selected: index == i,
                      button: true,
                      label: tabs[i].$2,
                      child: InkWell(
                        onTap: () => setState(() => index = i),
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          margin: const EdgeInsets.symmetric(horizontal: 2),
                          decoration: BoxDecoration(
                            color: index == i ? colors.primaryContainer : null,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                tabs[i].$1,
                                size: 22,
                                color: index == i
                                    ? colors.primary
                                    : colors.onSurfaceVariant,
                              ),
                              const SizedBox(height: 3),
                              Text(
                                tabs[i].$2,
                                style: TextStyle(
                                  fontSize: 10,
                                  color: index == i
                                      ? colors.primary
                                      : colors.onSurfaceVariant,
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
          ),
        ),
      ),
    );
  }
}
