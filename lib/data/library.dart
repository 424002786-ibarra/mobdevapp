import 'dart:convert';

import 'package:flutter/material.dart';

import 'book.dart';
import 'library_storage.dart';
import 'sample_books.dart';

class Library {
  Library._();

  static final Library instance = Library._();

  static const List<Color> coverColors = [
    Color(0xFF9AA23A),
    Color(0xFFF2C94C),
    Color(0xFFE8803A),
    Color(0xFF5B7FE0),
    Color(0xFF7A5CC7),
    Color(0xFF3FA796),
  ];

  String userName = 'Reader';
  final List<Book> books = buildSampleBooks();
  final List<Book> importedBooks = [];
  Future<void> _saveQueue = Future<void>.value();
  bool _initialized = false;
  int _nextBookId = 0;

  Future<void> initialize() async {
    if (_initialized) return;
    final saved = await readStoredLibrary();
    if (saved != null) {
      final decoded = jsonDecode(saved) as List<dynamic>;
      importedBooks
        ..clear()
        ..addAll(decoded.map(
          (item) => Book.fromJson(item as Map<String, dynamic>),
        ));
      for (final book in importedBooks) {
        book.persistenceId ??= _newPersistenceId();
      }
      books.insertAll(0, importedBooks);
    }
    final savedProgress = await readStoredProgress();
    if (savedProgress != null) {
      final progress = jsonDecode(savedProgress) as Map<String, dynamic>;
      for (final book in importedBooks) {
        final id = book.persistenceId;
        final state = id == null ? null : progress[id];
        if (state is Map<String, dynamic>) {
          book
            ..started = state['started'] as bool? ?? book.started
            ..lastPage = state['lastPage'] as int? ?? book.lastPage
            ..bookmarks.addAll(
              (state['bookmarks'] as List<dynamic>? ?? const <dynamic>[])
                  .map((page) => page as int),
            );
        }
      }
    }
    _initialized = true;
  }

  String _newPersistenceId() =>
      '${DateTime.now().microsecondsSinceEpoch}-${_nextBookId++}';

  Color nextCoverColor() => coverColors[books.length % coverColors.length];

  void signInAs(String emailOrName) {
    final raw =
        emailOrName.contains('@') ? emailOrName.split('@').first : emailOrName;
    final cleaned = raw.trim();
    userName = cleaned.isEmpty
        ? 'Reader'
        : cleaned[0].toUpperCase() + cleaned.substring(1);
  }

  void addBook(Book book) => books.insert(0, book);

  Future<void> addImportedBook(Book book) async {
    book.persistenceId ??= _newPersistenceId();
    importedBooks.insert(0, book);
    addBook(book);
    try {
      await persistLibrary();
    } catch (_) {
      importedBooks.remove(book);
      books.remove(book);
      rethrow;
    }
  }

  Future<void> persistLibrary() {
    final snapshot = jsonEncode(
      importedBooks.map((book) => book.toJson()).toList(),
    );
    final save = _saveQueue.then((_) => writeStoredLibrary(snapshot));
    _saveQueue = save.then<void>(
      (_) {},
      onError: (Object _, StackTrace __) {},
    );
    return save;
  }

  Future<void> persistProgress() {
    final progress = <String, Object?>{};
    for (final book in importedBooks) {
      final id = book.persistenceId;
      if (id == null) continue;
      progress[id] = {
        'started': book.started,
        'lastPage': book.lastPage,
        'bookmarks': book.bookmarks.toList()..sort(),
      };
    }
    final snapshot = jsonEncode(progress);
    final save = _saveQueue.then((_) => writeStoredProgress(snapshot));
    _saveQueue = save.then<void>(
      (_) {},
      onError: (Object _, StackTrace __) {},
    );
    return save;
  }
}
