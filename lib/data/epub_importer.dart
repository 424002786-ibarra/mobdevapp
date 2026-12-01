import 'dart:typed_data';

import 'package:epubx/epubx.dart';
import 'package:flutter/material.dart';
import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as html_parser;

import 'book.dart';

Future<Book> importEpub(
  Uint8List bytes, {
  required String fallbackTitle,
  required Color coverColor,
}) {
  return _createBook(
    EpubReader.readBook(bytes),
    fallbackTitle: fallbackTitle,
    coverColor: coverColor,
  );
}

Future<Book> _createBook(
  Future<EpubBook> epubFuture, {
  required String fallbackTitle,
  required Color coverColor,
}) async {
  final epub = await epubFuture;
  final chapters = <Chapter>[];

  void addChapters(List<EpubChapter>? epubChapters) {
    for (final epubChapter in epubChapters ?? const <EpubChapter>[]) {
      final body = _htmlToText(epubChapter.HtmlContent ?? '');
      if (body.isNotEmpty) {
        final title = epubChapter.Title?.trim();
        chapters.add(Chapter(
          title: title == null || title.isEmpty
              ? 'Chapter ${chapters.length + 1}'
              : title,
          body: body,
        ));
      }
      addChapters(epubChapter.SubChapters);
    }
  }

  addChapters(epub.Chapters);
  if (chapters.isEmpty) {
    throw const FormatException('This EPUB does not contain readable text.');
  }

  final title = epub.Title?.trim();
  final author = epub.Author?.trim();
  return Book(
    title: title == null || title.isEmpty ? fallbackTitle : title,
    author: author == null || author.isEmpty ? 'Unknown author' : author,
    color: coverColor,
    chapters: chapters,
  );
}

String _htmlToText(String html) {
  final body = html_parser.parse(html).body;
  if (body == null) return '';

  const blockTags = {
    'address',
    'article',
    'blockquote',
    'div',
    'h1',
    'h2',
    'h3',
    'h4',
    'h5',
    'h6',
    'li',
    'p',
    'section',
  };

  String extract(dom.Node node) {
    if (node is! dom.Element) {
      return node.nodeType == dom.Node.TEXT_NODE
          ? node.textContent() ?? ''
          : '';
    }
    if (node.localName == 'br') return '\n';

    final content = node.nodes.map(extract).join();
    return blockTags.contains(node.localName) ? '\n$content\n' : content;
  }

  return extract(body)
      .replaceAll(RegExp(r'[ \t]*\n[ \t]*'), '\n')
      .replaceAll(RegExp(r'\n{3,}'), '\n\n')
      .trim();
}
