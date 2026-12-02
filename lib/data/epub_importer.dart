import 'dart:typed_data';

import 'package:epubx/epubx.dart';
import 'package:flutter/material.dart';
import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as html_parser;

import 'book.dart';

/// Reads an EPUB file and returns the book data used by the app.
Future<Book> importEpub(
  Uint8List bytes, {
  required String fallbackTitle,
  required Color coverColor,
}) async {
  final bookRef = await EpubReader.openBook(bytes);
  final epub = EpubBook()
    ..Schema = bookRef.Schema
    ..Title = bookRef.Title
    ..Author = bookRef.Author
    ..Content = await EpubReader.readContent(bookRef.Content!);
  return bookFromEpub(
    epub,
    fallbackTitle: fallbackTitle,
    coverColor: coverColor,
  );
}

/// Builds chapters in spine order, then finds the book title, author, and cover.
Book bookFromEpub(
  EpubBook epub, {
  required String fallbackTitle,
  required Color coverColor,
}) {
  final chapters = <Chapter>[];
  final package = epub.Schema?.Package;
  final manifestItems = package?.Manifest?.Items ?? const <EpubManifestItem>[];
  final spineItems = package?.Spine?.Items ?? const <EpubSpineItemRef>[];
  final htmlFiles = epub.Content?.Html ?? const <String, EpubTextContentFile>{};
  final htmlByHref = {
    for (final entry in htmlFiles.entries)
      _normalizeHref(entry.key): entry.value,
  };
  final chapterTitles = <String, String>{};

  void collectChapterTitles(List<EpubChapter>? epubChapters) {
    for (final epubChapter in epubChapters ?? const <EpubChapter>[]) {
      final href = epubChapter.ContentFileName;
      final title = epubChapter.Title?.trim();
      if (href != null && title != null && title.isNotEmpty) {
        chapterTitles.putIfAbsent(_normalizeHref(href), () => title);
      }
      collectChapterTitles(epubChapter.SubChapters);
    }
  }

  collectChapterTitles(epub.Chapters);
  void collectNavigationTitles(List<EpubNavigationPoint>? points) {
    for (final point in points ?? const <EpubNavigationPoint>[]) {
      final source = point.Content?.Source;
      final labels = point.NavigationLabels;
      String? title;
      for (final label in labels ?? const <EpubNavigationLabel>[]) {
        final labelText = label.Text?.trim();
        if (labelText != null && labelText.isNotEmpty) {
          title = labelText;
          break;
        }
      }
      final resolvedTitle = title;
      if (source != null && resolvedTitle != null) {
        chapterTitles.putIfAbsent(
          _normalizeHref(source),
          () => resolvedTitle,
        );
      }
      collectNavigationTitles(point.ChildNavigationPoints);
    }
  }

  collectNavigationTitles(epub.Schema?.Navigation?.NavMap?.Points);

  for (final spineItem in spineItems) {
    // Non-linear spine entries are supplementary, so they are not read as chapters.
    if (spineItem.IsLinear == false) continue;

    final manifestItem = manifestItems.cast<EpubManifestItem?>().firstWhere(
          (item) => item?.Id == spineItem.IdRef,
          orElse: () => null,
        );
    final href = manifestItem?.Href;
    if (href == null) continue;

    final content = htmlByHref[_normalizeHref(href)]?.Content;
    if (content == null) continue;

    final body = _htmlToText(content);
    final parsed = html_parser.parse(content);
    final heading = parsed.querySelector('h1, h2, h3')?.text.trim();
    final navTitle = chapterTitles[_normalizeHref(href)];
    final title = navTitle?.isNotEmpty == true
        ? navTitle!
        : heading?.isNotEmpty == true
            ? heading!
            : 'Chapter ${chapters.length + 1}';
    chapters.add(Chapter(title: title, body: body));
  }

  if (chapters.isEmpty) {
    throw const FormatException(
        'This EPUB does not contain readable chapters.');
  }

  final title = epub.Title?.trim();
  final author = epub.Author?.trim();
  return Book(
    title: title == null || title.isEmpty ? fallbackTitle : title,
    author: author == null || author.isEmpty ? 'Unknown author' : author,
    color: coverColor,
    chapters: chapters,
    coverBytes: _findCoverBytes(epub, manifestItems),
  );
}

/// Normalizes EPUB paths so encoded links match files listed in the manifest.
String _normalizeHref(String href) {
  final withoutAnchor = href.split('#').first.split('?').first;
  final decoded = Uri.decodeFull(withoutAnchor).replaceAll('\\', '/');
  final segments = <String>[];
  for (final segment in decoded.split('/')) {
    if (segment.isEmpty || segment == '.') continue;
    if (segment == '..' && segments.isNotEmpty) {
      segments.removeLast();
    } else {
      segments.add(segment);
    }
  }
  return segments.join('/');
}

/// Finds the cover image using either EPUB 2 metadata or the EPUB 3 manifest.
Uint8List? _findCoverBytes(
  EpubBook epub,
  List<EpubManifestItem> manifestItems,
) {
  final metadata = epub.Schema?.Package?.Metadata;
  final coverMetaIds = metadata?.MetaItems
      ?.where((meta) => meta.Name?.toLowerCase() == 'cover')
      .map((meta) => meta.Content)
      .whereType<String>()
      .toList();
  final coverMetaId =
      coverMetaIds == null || coverMetaIds.isEmpty ? null : coverMetaIds.first;
  final coverManifestItems = manifestItems.where((item) {
    final properties = item.Properties?.split(RegExp(r'\s+')) ?? const [];
    return properties.contains('cover-image') ||
        (coverMetaId != null && item.Id == coverMetaId);
  }).toList();
  if (coverManifestItems.isEmpty) return null;
  final coverManifestItem = coverManifestItems.first;

  final href = coverManifestItem.Href;
  if (href == null) return null;
  final images = epub.Content?.Images ?? const <String, EpubByteContentFile>{};
  for (final entry in images.entries) {
    if (_normalizeHref(entry.key) == _normalizeHref(href)) {
      final content = entry.value.Content;
      return content == null ? null : Uint8List.fromList(content);
    }
  }
  final files = epub.Content?.AllFiles ?? const <String, EpubContentFile>{};
  for (final entry in files.entries) {
    final file = entry.value;
    if (_normalizeHref(entry.key) == _normalizeHref(href) &&
        file is EpubByteContentFile) {
      final content = file.Content;
      return content == null ? null : Uint8List.fromList(content);
    }
  }
  return null;
}

/// Extracts readable text while keeping paragraph breaks and image alt text.
String _htmlToText(String html) {
  final body = html_parser.parse(html).body;
  if (body == null) return '';

  const blockTags = {
    'address',
    'article',
    'blockquote',
    'dd',
    'div',
    'dt',
    'h1',
    'h2',
    'h3',
    'h4',
    'h5',
    'h6',
    'li',
    'p',
    'pre',
    'section',
    'tr',
  };
  const ignoredTags = {'script', 'style', 'noscript', 'template'};

  for (final element
      in body.querySelectorAll('script, style, noscript, template')) {
    element.remove();
  }

  String extract(dom.Node node) {
    if (node is! dom.Element) {
      return node.nodeType == dom.Node.TEXT_NODE
          ? node.textContent() ?? ''
          : '';
    }
    if (node.localName == 'br') return '\n';
    if (ignoredTags.contains(node.localName)) return '';
    if (node.localName == 'img') return ' ${node.attributes['alt'] ?? ''} ';

    final content = node.nodes.map(extract).join();
    return blockTags.contains(node.localName) ? '\n$content\n' : content;
  }

  return extract(body)
      .replaceAll(RegExp(r'[ \t]*\n[ \t]*'), '\n')
      .replaceAll(RegExp(r'\n{3,}'), '\n\n')
      .trim();
}
