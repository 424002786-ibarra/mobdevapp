// Chooses a storage backend for the current platform.
import 'library_storage_stub.dart'
    if (dart.library.io) 'library_storage_io.dart'
    if (dart.library.html) 'library_storage_web.dart' as implementation;

Future<String?> readStoredLibrary() => implementation.readStoredLibrary();

Future<void> writeStoredLibrary(String contents) =>
    implementation.writeStoredLibrary(contents);

Future<String?> readStoredProgress() => implementation.readStoredProgress();

Future<void> writeStoredProgress(String contents) =>
    implementation.writeStoredProgress(contents);
