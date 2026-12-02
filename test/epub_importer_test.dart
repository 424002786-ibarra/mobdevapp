import 'package:ebookconnect_week14/data/epub_importer.dart';
import 'package:epubx/epubx.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('imports every linear spine document and resolves EPUB 3 cover', () {
    const coverBytes = [1, 2, 3, 4];
    final epub = EpubBook()
      ..Title = 'Spine book'
      ..Author = 'Reader'
      ..Schema = (EpubSchema()
        ..Package = (EpubPackage()
          ..Manifest = (EpubManifest()
            ..Items = [
              EpubManifestItem()
                ..Id = 'cover'
                ..Href = 'images/front-cover.png'
                ..Properties = 'cover-image',
              EpubManifestItem()
                ..Id = 'first'
                ..Href = 'text/first.xhtml',
              EpubManifestItem()
                ..Id = 'middle'
                ..Href = 'text/middle.xhtml',
              EpubManifestItem()
                ..Id = 'appendix'
                ..Href = 'text/appendix.xhtml',
            ])
          ..Spine = (EpubSpine()
            ..Items = [
              EpubSpineItemRef()
                ..IdRef = 'first'
                ..IsLinear = true,
              EpubSpineItemRef()
                ..IdRef = 'middle'
                ..IsLinear = true,
              EpubSpineItemRef()
                ..IdRef = 'appendix'
                ..IsLinear = false,
            ])))
      ..Content = (EpubContent()
        ..Html = {
          'text/first.xhtml': (EpubTextContentFile()
            ..Content = '<h1>Opening</h1><p>First <em>chapter</em>.</p>'),
          'text/middle.xhtml': (EpubTextContentFile()
            ..Content = '<p>Second chapter.</p>'),
        }
        ..Images = {
          'images/front-cover.png': (EpubByteContentFile()
            ..Content = coverBytes),
        });

    final book = bookFromEpub(
      epub,
      fallbackTitle: 'Fallback',
      coverColor: Colors.blue,
    );

    expect(book.title, 'Spine book');
    expect(book.chapters.map((chapter) => chapter.title), [
      'Opening',
      'Chapter 2',
    ]);
    expect(book.chapters.last.body, 'Second chapter.');
    expect(book.coverBytes, coverBytes);
    expect(book.chapters.length, 2);
  });
}
