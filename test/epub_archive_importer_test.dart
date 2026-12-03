import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:ebookconnect_week14/data/book.dart';
import 'package:ebookconnect_week14/data/epub_importer.dart';
import 'package:ebookconnect_week14/screens/reader_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('imports EPUB 3 with optional missing scripts and linked images',
      () async {
    final png = Uint8List.fromList(
      [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A],
    );
    final book = await importEpub(
      _epubBytes(png: png),
      fallbackTitle: 'Fallback',
      coverColor: Colors.blue,
    );

    expect(book.title, 'Archive book');
    expect(book.author, 'Reader');
    expect(book.coverBytes, png);
    expect(book.imageResources.keys, contains('OPS/Images/cover a.png'));
    expect(book.imageResources.keys, contains('OPS/Images/detail.png'));

    final imageKeys = book.pages
        .expand((page) => page.paragraphs)
        .map(epubImageKeyFromMarker)
        .whereType<String>()
        .toSet();
    expect(imageKeys, contains('OPS/Images/cover a.png'));
    expect(imageKeys, contains('OPS/Images/detail.png'));

    final restored = Book.fromJson(book.toJson());
    expect(
      restored.epubImageBytes('OPS/Images/detail.png'),
      [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A],
    );
  });

  test('imports EPUB 2 cover metadata', () async {
    final png = Uint8List.fromList(
      [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A],
    );
    final book = await importEpub(
      _epubBytes(png: png, version: '2.0'),
      fallbackTitle: 'Fallback',
      coverColor: Colors.blue,
    );

    expect(book.coverBytes, png);
  });

  test('reports a missing spine document as a required resource', () async {
    expect(
      () => importEpub(
        _epubBytes(
          png: Uint8List.fromList(
            [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A],
          ),
          includeChapter: false,
        ),
        fallbackTitle: 'Fallback',
        coverColor: Colors.blue,
      ),
      throwsA(
        isA<FormatException>().having(
          (error) => error.message,
          'message',
          contains('Required EPUB resource'),
        ),
      ),
    );
  });

  testWidgets('reader renders extracted SVG image markers', (tester) async {
    const imageKey = 'inline-svg-0';
    const svg =
        '<svg xmlns="http://www.w3.org/2000/svg" width="10" height="10"><rect width="10" height="10" fill="red"/></svg>';
    final book = Book(
      title: 'Image book',
      author: 'Reader',
      color: Colors.blue,
      chapters: [
        Chapter(title: 'Illustrations', body: epubImageMarker(imageKey)),
      ],
      imageResources: {
        imageKey: EpubImageResource.fromBytes('image/svg+xml', svg.codeUnits),
      },
    );

    await tester.pumpWidget(MaterialApp(home: ReaderScreen(book: book)));
    await tester.pumpAndSettle();

    expect(find.byType(SvgPicture), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

Uint8List _epubBytes({
  required Uint8List png,
  String version = '3.0',
  bool includeChapter = true,
}) {
  final archive = Archive()
    ..addFile(ArchiveFile.string(
      'META-INF/container.xml',
      '''
<?xml version="1.0"?>
<container xmlns="urn:oasis:names:tc:opendocument:xmlns:container" version="1.0">
  <rootfiles><rootfile full-path="OPS/package.opf" media-type="application/oebps-package+xml"/></rootfiles>
</container>
''',
    ))
    ..addFile(ArchiveFile.string(
      'OPS/package.opf',
      '''
<?xml version="1.0"?>
<package xmlns="http://www.idpf.org/2007/opf" version="$version">
  <metadata xmlns:dc="http://purl.org/dc/elements/1.1/">
    <dc:title>Archive book</dc:title>
    <dc:creator>Reader</dc:creator>
    <meta name="cover" content="cover"/>
  </metadata>
  <manifest>
    <item id="cover" href="images/Cover%20A.PNG" media-type="image/png" properties="cover-image"/>
    <item id="chapter" href="Text/chapter.xhtml" media-type="application/xhtml+xml"/>
    <item id="script" href="../js/kobo.js" media-type="application/javascript"/>
  </manifest>
  <spine><itemref idref="chapter"/></spine>
</package>
''',
    ))
    ..addFile(ArchiveFile.string(
      'OPS/Styles/main.css',
      "p { background-image: url('../IMAGES/detail.png'); }",
    ))
    ..addFile(ArchiveFile('OPS/Images/cover a.png', png.length, png))
    ..addFile(ArchiveFile('OPS/Images/detail.png', png.length, png));

  if (includeChapter) {
    archive.addFile(ArchiveFile.string(
      'OPS/Text/chapter.xhtml',
      '''
<html xmlns="http://www.w3.org/1999/xhtml">
  <head><link rel="stylesheet" href="../Styles/main.css"/></head>
  <body><h1>Chapter title</h1><p>Text</p>
    <img src="../Images/Cover%20A.PNG" alt="Cover"/>
  </body>
</html>
''',
    ));
  }

  return Uint8List.fromList(ZipEncoder().encode(archive)!);
}
