import 'package:web/web.dart' as web;

import 'local_storage.dart';

class PlatformLocalStorage implements LocalStorage {
  static const _key = 'campuslife-v1';
  @override
  Future<String?> read() async => web.window.localStorage.getItem(_key);
  @override
  Future<void> write(String value) async =>
      web.window.localStorage.setItem(_key, value);
}
