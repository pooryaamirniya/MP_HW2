import 'dart:async';
import 'dart:js_interop';

import 'package:web/web.dart' as web;

Future<bool> saveBackupFile(String json) async {
  final blob = web.Blob(
    [json.toJS].toJS,
    web.BlobPropertyBag(type: 'application/json;charset=utf-8'),
  );
  final url = web.URL.createObjectURL(blob);
  final anchor = web.HTMLAnchorElement()
    ..href = url
    ..download = 'CampusLife-401170518.json';
  anchor.click();
  Timer(const Duration(seconds: 1), () => web.URL.revokeObjectURL(url));
  return true;
}

Future<String?> readBackupFile() {
  final result = Completer<String?>();
  final input = web.HTMLInputElement()
    ..type = 'file'
    ..accept = '.json,application/json';
  Future<void> loadSelectedFile() async {
    final file = input.files?.item(0);
    if (file == null) {
      result.complete(null);
      return;
    }
    if (file.size > 5 * 1024 * 1024) {
      result.completeError(const FormatException('Backup file is too large.'));
      return;
    }
    try {
      result.complete((await file.text().toDart).toDart);
    } catch (error, stack) {
      result.completeError(error, stack);
    }
  }

  input.onchange = ((web.Event _) {
    unawaited(loadSelectedFile());
  }).toJS;
  input.oncancel = ((web.Event _) {
    if (!result.isCompleted) result.complete(null);
  }).toJS;
  input.click();
  return result.future;
}
