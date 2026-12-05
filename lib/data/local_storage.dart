import 'local_storage_native.dart'
    if (dart.library.js_interop) 'local_storage_web.dart'
    as platform;

abstract class LocalStorage {
  Future<String?> read();
  Future<void> write(String value);
}

LocalStorage createLocalStorage() => platform.PlatformLocalStorage();

class MemoryLocalStorage implements LocalStorage {
  String? value;
  @override
  Future<String?> read() async => value;
  @override
  Future<void> write(String value) async {
    this.value = value;
  }
}
