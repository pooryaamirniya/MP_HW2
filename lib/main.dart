import 'package:flutter/material.dart';

import 'app.dart';
import 'data/campus_store.dart';
import 'data/device_reminders.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = CampusStore();
  await store.load();
  DeviceReminders.bind(store);
  runApp(CampusLifeApp(store: store));
}
