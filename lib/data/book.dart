import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

const _epubImageMarkerPrefix = '\uE000EPUB_IMAGE:';
const _epubImageMarkerSuffix = '\uE001';

String epubImageMarker(String key) =>
    '$_epubImageMarkerPrefix${base64Url.encode(utf8.encode(key)).replaceAll('=', '')}$_epubImageMarkerSuffix';

String? epubImageKeyFromMarker(String paragraph) {
  final value = paragraph.trim();
  if (!value.startsWith(_epubImageMarkerPrefix) ||
      !value.endsWith(_epubImageMarkerSuffix)) {
    return null;
  }
  final encoded = value.substring(
    _epubImageMarkerPrefix.length,
    value.length - _epubImageMarkerSuffix.length,
  );
  return utf8.decode(base64Url.decode(encoded.padRight(
    ((encoded.length + 3) ~/ 4) * 4,
    '=',
  )));
}

/// A chapter's title and extracted text.
class Chapter {
  const Chapter({required this.title, required this.body});

  final String title;

  /// Paragraphs separated by a blank line.
  final String body;
}

/// A page's paragraphs and the chapter it begins in.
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

/// Stores a referenced EPUB image in its original encoded form.
class EpubImageResource {
  const EpubImageResource({
    required this.mimeType,
    required this.base64Data,
  });

  final String mimeType;
  final String base64Data;

  factory EpubImageResource.fromBytes(String mimeType, List<int> bytes) =>
      EpubImageResource(
        mimeType: mimeType,
        base64Data: base64Encode(bytes),
      );

  factory EpubImageResource.fromJson(Map<String, dynamic> json) =>
      EpubImageResource(
        mimeType: json['mimeType'] as String,
        base64Data: json['data'] as String,
      );

  Map<String, Object?> toJson() => {
        'mimeType': mimeType,
        'data': base64Data,
      };
}

/// Holds a book's chapters, cover, reading position, and bookmarks.
class Book {
  Book({
    required this.title,
    required this.author,
    required this.color,
    required this.chapters,
    this.coverBytes,
    this.imageResources = const <String, EpubImageResource>{},
  });

  final String title;
  final String author;
  final Color color;
  final List<Chapter> chapters;
  final Uint8List? coverBytes;
  final Map<String, EpubImageResource> imageResources;

  bool started = false;
  int lastPage = 0;
  String? persistenceId;
  final Set<int> bookmarks = <int>{};

  List<BookPage>? _pages;
  final Map<String, Uint8List> _decodedImageCache = {};

  /// Creates the page list only when the reader first needs it.
  List<BookPage> get pages => _pages ??= _paginate();

  /// Decodes images on demand and retains only a small recent-image cache.
  Uint8List? epubImageBytes(String key) {
    final cached = _decodedImageCache.remove(key);
    if (cached != null) {
      _decodedImageCache[key] = cached;
      return cached;
    }

    final resource = imageResources[key];
    if (resource == null) return null;

    final bytes = Uint8List.fromList(base64Decode(resource.base64Data));
    _decodedImageCache[key] = bytes;
    if (_decodedImageCache.length > 4) {
      _decodedImageCache.remove(_decodedImageCache.keys.first);
    }
    return bytes;
  }

  void clearEpubImageCache() => _decodedImageCache.clear();

  /// Restores a saved book and its reading state from JSON.
  factory Book.fromJson(Map<String, dynamic> json) {
    final savedImages =
        json['imageResources'] as Map<String, dynamic>? ?? const {};
    final book = Book(
      title: json['title'] as String,
      author: json['author'] as String,
      color: Color((json['color'] as num).toInt()),
      coverBytes: json['cover'] == null
          ? null
          : Uint8List.fromList(base64Decode(json['cover'] as String)),
      chapters: (json['chapters'] as List<dynamic>)
          .map((chapter) => Chapter(
                title: (chapter as Map<String, dynamic>)['title'] as String,
                body: chapter['body'] as String,
              ))
          .toList(),
      imageResources: {
        for (final entry in savedImages.entries)
          entry.key: EpubImageResource.fromJson(
            entry.value as Map<String, dynamic>,
          ),
      },
    )
      ..started = json['started'] as bool? ?? false
      ..lastPage = json['lastPage'] as int? ?? 0
      ..persistenceId = json['id'] as String?
      ..bookmarks.addAll(
        (json['bookmarks'] as List<dynamic>? ?? const <dynamic>[])
            .map((page) => page as int),
      );
    return book;
  }

  /// Converts the book and its saved state into data for local storage.
  Map<String, Object?> toJson() => {
        'title': title,
        'author': author,
        'id': persistenceId,
        'color': color.toARGB32(),
        'cover': coverBytes == null ? null : base64Encode(coverBytes!),
        'imageResources': {
          for (final entry in imageResources.entries)
            entry.key: entry.value.toJson(),
        },
        'chapters': [
          for (final chapter in chapters)
            {'title': chapter.title, 'body': chapter.body},
        ],
        'started': started,
        'lastPage': lastPage,
        'bookmarks': bookmarks.toList()..sort(),
      };

  /// Returns how much of the book has been read as a value from 0 to 1.
  double get progress {
    if (pages.isEmpty) return 0;
    return ((lastPage + 1) / pages.length).clamp(0.0, 1.0);
  }

  /// Finds the first page belonging to the requested chapter.
  int chapterStartPage(int chapterIndex) =>
      pages.indexWhere((p) => p.chapterIndex == chapterIndex);

  /// Splits chapters into reader pages without losing empty chapters.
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
      var hasPage = false;

      for (final p in paragraphs) {
        if (current.isNotEmpty && length + p.length > pageLimit) {
          result.add(BookPage(
            chapterIndex: c,
            isChapterStart: first,
            paragraphs: current,
          ));
          hasPage = true;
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
        hasPage = true;
      }

      if (!hasPage) {
        result.add(BookPage(
          chapterIndex: c,
          isChapterStart: true,
          paragraphs: const <String>[],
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
