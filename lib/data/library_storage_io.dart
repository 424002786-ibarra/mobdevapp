import 'dart:io';

import 'package:path_provider/path_provider.dart';

Future<File> _libraryFile() async {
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

Future<String?> readStoredLibrary() async {
  final file = await _libraryFile();
  if (!await file.exists()) return null;
  return file.readAsString();
}

Future<void> writeStoredLibrary(String contents) async {
  final file = await _libraryFile();
  await file.writeAsString(contents, flush: true);
}

Future<String?> readStoredProgress() async {
  final file = await _progressFile();
  if (!await file.exists()) return null;
  return file.readAsString();
}

Future<void> writeStoredProgress(String contents) async {
  final file = await _progressFile();
  await file.writeAsString(contents, flush: true);
}
