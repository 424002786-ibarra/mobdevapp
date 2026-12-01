import 'package:shared_preferences/shared_preferences.dart';

// Store book content and reading progress separately to keep progress writes small.
const _libraryKey = 'ebookconnect.imported_library';
const _progressKey = 'ebookconnect.reading_progress';

Future<String?> readStoredLibrary() async {
  final preferences = await SharedPreferences.getInstance();
  return preferences.getString(_libraryKey);
}

Future<void> writeStoredLibrary(String contents) async {
  final preferences = await SharedPreferences.getInstance();
  if (!await preferences.setString(_libraryKey, contents)) {
    throw StateError('The browser did not save the imported library.');
  }
}

Future<String?> readStoredProgress() async {
  final preferences = await SharedPreferences.getInstance();
  return preferences.getString(_progressKey);
}

Future<void> writeStoredProgress(String contents) async {
  final preferences = await SharedPreferences.getInstance();
  if (!await preferences.setString(_progressKey, contents)) {
    throw StateError('The browser did not save reading progress.');
  }
}
