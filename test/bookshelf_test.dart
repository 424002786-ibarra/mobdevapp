import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ebookconnect_week14/data/book.dart';
import 'package:ebookconnect_week14/data/library.dart' as app_library;
import 'package:ebookconnect_week14/screens/bookshelf_screen.dart';

void main() {
  testWidgets('bookshelf confirms before deleting an imported book', (
    WidgetTester tester,
  ) async {
    final library = app_library.Library.instance;
    final book = Book(
      title: 'Book to remove',
      author: 'Reader',
      color: Colors.teal,
      chapters: const [Chapter(title: 'Chapter 1', body: 'Text.')],
    );
    library.importedBooks.add(book);
    addTearDown(() => library.importedBooks.remove(book));

    await tester.pumpWidget(const MaterialApp(home: BookshelfScreen()));
    await tester.tap(find.byTooltip('Delete Book to remove'));
    await tester.pumpAndSettle();

    expect(
      find.text('Remove "Book to remove" from your bookshelf?'),
      findsOneWidget,
    );

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(find.text('Book to remove'), findsOneWidget);
  });
}
