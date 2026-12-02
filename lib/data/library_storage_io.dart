import 'dart:io';

import 'package:path_provider/path_provider.dart';

Future<File> _libraryFile() async {
  // Keep the imported library in the app's private support directory.
  final supportDirectory = await getApplicationSupportDirectory();
  final directory = Directory(
    '${supportDirectory.path}${Platform.pathSeparator}ebookconnect',
  );
  await directory.create(recursive: true);
  return File('${directory.path}${Platform.pathSeparator}library.json');
}

Future<File> _progressFile() async {
  final libraryFile = await _libraryFile();
  return File(
    '${libraryFile.parent.path}${Platform.pathSeparator}progress.json',
  );
}

/// Reads the saved library file, or returns null when no book has been imported.
Future<String?> readStoredLibrary() async {
  final file = await _libraryFile();
  if (!await file.exists()) return null;
  return file.readAsString();
}

/// Writes imported books to the app's local support folder.
Future<void> writeStoredLibrary(String contents) async {
  final file = await _libraryFile();
  await file.writeAsString(contents, flush: true);
}

/// Reads saved page positions and bookmarks when a progress file exists.
Future<String?> readStoredProgress() async {
  final file = await _progressFile();
  if (!await file.exists()) return null;
  return file.readAsString();
}

/// Saves page positions and bookmarks separately from the EPUB content.
Future<void> writeStoredProgress(String contents) async {
  final file = await _progressFile();
  await file.writeAsString(contents, flush: true);
}
