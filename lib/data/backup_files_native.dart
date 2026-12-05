import 'package:flutter/services.dart';

const _files = MethodChannel('campuslife/files');
Future<bool> saveBackupFile(String json) async =>
    await _files.invokeMethod<bool>('exportJson', json) ?? false;
Future<String?> readBackupFile() => _files.invokeMethod<String>('importJson');
