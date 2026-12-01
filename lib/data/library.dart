import 'package:flutter/material.dart';

import 'book.dart';
import 'sample_books.dart';

/// In-memory library + session. Replace with a real backend/storage later.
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

  void addImportedBook(Book book) {
    importedBooks.insert(0, book);
    addBook(book);
  }
}
