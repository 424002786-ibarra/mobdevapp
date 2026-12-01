import 'package:flutter/material.dart';

class Chapter {
  const Chapter({required this.title, required this.body});

  final String title;

  /// Paragraphs separated by a blank line.
  final String body;
}

class BookPage {
  const BookPage({
    required this.chapterIndex,
    required this.isChapterStart,
    required this.paragraphs,
  });

  final int chapterIndex;
  final bool isChapterStart;
  final List<String> paragraphs;
}

class Book {
  Book({
    required this.title,
    required this.author,
    required this.color,
    required this.chapters,
  });

  final String title;
  final String author;
  final Color color;
  final List<Chapter> chapters;

  bool started = false;
  int lastPage = 0;
  final Set<int> bookmarks = <int>{};

  List<BookPage>? _pages;

  List<BookPage> get pages => _pages ??= _paginate();

  double get progress {
    if (pages.isEmpty) return 0;
    return ((lastPage + 1) / pages.length).clamp(0.0, 1.0);
  }

  int chapterStartPage(int chapterIndex) =>
      pages.indexWhere((p) => p.chapterIndex == chapterIndex);

  List<BookPage> _paginate() {
    const pageLimit = 1100;
    final result = <BookPage>[];

    for (var c = 0; c < chapters.length; c++) {
      final paragraphs = chapters[c]
          .body
          .split(RegExp(r'\n\s*\n'))
          .map((p) => p.trim())
          .where((p) => p.isNotEmpty)
          .expand(_chunk);

      var current = <String>[];
      var length = 0;
      var first = true;

      for (final p in paragraphs) {
        if (current.isNotEmpty && length + p.length > pageLimit) {
          result.add(BookPage(
            chapterIndex: c,
            isChapterStart: first,
            paragraphs: current,
          ));
          first = false;
          current = <String>[];
          length = 0;
        }
        current.add(p);
        length += p.length;
      }

      if (current.isNotEmpty) {
        result.add(BookPage(
          chapterIndex: c,
          isChapterStart: first,
          paragraphs: current,
        ));
      }
    }

    if (result.isEmpty) {
      result.add(const BookPage(
        chapterIndex: 0,
        isChapterStart: true,
        paragraphs: ['This book has no content.'],
      ));
    }
    return result;
  }

  /// Splits very long paragraphs (e.g. pasted text) into page-sized pieces.
  static Iterable<String> _chunk(String p) sync* {
    if (p.length <= 1400) {
      yield p;
      return;
    }
    var buffer = StringBuffer();
    for (final word in p.split(RegExp(r'\s+'))) {
      if (buffer.length > 0 && buffer.length + word.length + 1 > 1000) {
        yield buffer.toString().trim();
        buffer = StringBuffer();
      }
      buffer.write('$word ');
    }
    if (buffer.length > 0) yield buffer.toString().trim();
  }
}
