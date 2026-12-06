/// Exports real Flutter UI previews without golden comparisons.
/// Run: flutter test test/preview_capture_test.dart --dart-define CAPTURE_PREVIEWS=true
library;

import 'dart:io';
import 'dart:ui' as ui;

import 'package:campus_life/app.dart';
import 'package:campus_life/core/persian_date.dart';
import 'package:campus_life/data/campus_store.dart';
import 'package:campus_life/data/local_storage.dart';
import 'package:campus_life/screens/course_pages.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('capture CampusLife UI previews', (tester) async {
    for (final font in {
      'BNazanin': [
        'assets/fonts/BNazanin.ttf',
        'assets/fonts/BNazanin-Bold.ttf',
      ],
      'MaterialIcons': ['fonts/MaterialIcons-Regular.otf'],
    }.entries) {
      final loader = FontLoader(font.key);
      for (final asset in font.value) {
        loader.addFont(rootBundle.load(asset));
      }
      await loader.load();
    }
    // Widget tests replace platform fallbacks with Ahem. Load the SDK's real
    // Latin fallback too, so mixed Persian/Latin course titles stay legible.
    var sdk = File(Platform.resolvedExecutable).parent;
    while (!Directory('${sdk.path}/bin/cache/artifacts/material_fonts')
        .existsSync()) {
      if (sdk.parent.path == sdk.path) {
        throw StateError('Flutter material font directory was not found');
      }
      sdk = sdk.parent;
    }
    for (final family in ['Arial', 'Roboto']) {
      final loader = FontLoader(family);
      for (final weight in ['regular', 'bold']) {
        final font = File(
          '${sdk.path}/bin/cache/artifacts/material_fonts/roboto-$weight.ttf',
        ).readAsBytesSync();
        loader.addFont(Future.value(ByteData.sublistView(font)));
      }
      await loader.load();
    }

    tester.view.physicalSize = const Size(412, 892);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final store = CampusStore(storage: MemoryLocalStorage())..onboarded = true;
    final boundaryKey = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(
        key: boundaryKey,
        child: CampusLifeApp(store: store),
      ),
    );
    await tester.pumpAndSettle();

    Future<void> capture(String name) async {
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final boundary =
          boundaryKey.currentContext!.findRenderObject()!
              as RenderRepaintBoundary;
      await tester.runAsync(() async {
        final screenshot = await boundary.toImage(pixelRatio: 1);
        final bytes = await screenshot.toByteData(
          format: ui.ImageByteFormat.png,
        );
        final directory = Directory('output/screenshots');
        await directory.create(recursive: true);
        await File('${directory.path}/$name.png')
            .writeAsBytes(bytes!.buffer.asUint8List());
        screenshot.dispose();
      });
    }

    Future<void> tab(String label) async {
      await tester.tap(find.text(label).last);
      await tester.pumpAndSettle();
    }

    await capture('home');
    await tab('دروس');
    await capture('courses');
    await tester.enterText(find.byType(TextField).first, 'ساختمان داده‌ها');
    await tester.pumpAndSettle();
    final structuresCourse = find.descendant(
      of: find.byType(CourseTile),
      matching: find.text('ساختمان داده‌ها'),
    );
    await tester.tap(structuresCourse);
    await tester.pumpAndSettle();
    await tester.tap(find.text('تمرین‌ها'));
    await tester.pumpAndSettle();
    await capture('course-details-assignments');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tab('برنامه');
    await tester.tap(find.text('۲شنبه'));
    await tester.pumpAndSettle();
    await capture('timetable');
    await tab('تقویم');
    final todayLabel = dateLabel(DateTime.now());
    final today = find.byWidgetPredicate(
      (widget) =>
          widget is Semantics &&
          widget.properties.label?.startsWith('$todayLabel، امروز,') == true,
    );
    await tester.tap(today);
    await tester.pumpAndSettle();
    await capture('calendar');
    await tab('پروفایل');
    await capture('profile');
    await tab('خانه');
    store.themeMode = ThemeMode.dark;
    await store.save();
    await tester.pumpAndSettle();
    await capture('dark-home');
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  }, skip: !const bool.fromEnvironment('CAPTURE_PREVIEWS'));
}
