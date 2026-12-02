/// Reports unsupported storage instead of silently losing the reader's data.
Future<String?> readStoredLibrary() async {
  throw UnsupportedError('Persistent library storage is not supported here.');
}

Future<void> writeStoredLibrary(String contents) async {
  throw UnsupportedError('Persistent library storage is not supported here.');
}

Future<String?> readStoredProgress() async {
  throw UnsupportedError('Persistent library storage is not supported here.');
}

Future<void> writeStoredProgress(String contents) async {
  throw UnsupportedError('Persistent library storage is not supported here.');
}
