import 'dart:io';

import 'package:path_provider/path_provider.dart';

import 'local_storage.dart';

class PlatformLocalStorage implements LocalStorage {
  Future<File> _file() async {
    final directory = await getApplicationDocumentsDirectory();
    return File('${directory.path}${Platform.pathSeparator}campuslife-v1.json');
  }

  @override
  Future<String?> read() async {
    final file = await _file();
    return await file.exists() ? file.readAsString() : null;
  }

  @override
  Future<void> write(String value) async {
    final file = await _file();
    // Write then rename to avoid leaving a half-written database after shutdown.
    final temporary = File('${file.path}.tmp');
    await temporary.writeAsString(value, flush: true);
    await temporary.rename(file.path);
  }
}
