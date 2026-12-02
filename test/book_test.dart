import 'dart:typed_data';

import 'package:ebookconnect_week14/data/book.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('book persistence keeps reading position, bookmarks and cover', () {
    final original = Book(
      title: 'Saved book',
      author: 'Reader',
      color: Colors.teal,
      coverBytes: Uint8List.fromList([1, 2, 3]),
      chapters: const [
        Chapter(title: 'Empty chapter', body: ''),
        Chapter(title: 'Next chapter', body: 'Saved text.'),
      ],
    )
      ..started = true
      ..lastPage = 1
      ..persistenceId = 'imported-book'
      ..bookmarks.add(1);

    final restored = Book.fromJson(original.toJson());

    expect(restored.title, original.title);
    expect(restored.chapters.map((chapter) => chapter.title), [
      'Empty chapter',
      'Next chapter',
    ]);
    expect(restored.coverBytes, original.coverBytes);
    expect(restored.persistenceId, 'imported-book');
    expect(restored.started, isTrue);
    expect(restored.lastPage, 1);
    expect(restored.bookmarks, {1});
  });

  test('empty spine chapter remains reachable in pagination', () {
    final book = Book(
      title: 'Image-only chapter',
      author: 'Reader',
      color: Colors.teal,
      chapters: const [Chapter(title: 'Illustrations', body: '')],
    );

    expect(book.chapterStartPage(0), 0);
    expect(book.pages.single.isChapterStart, isTrue);
  });
}
