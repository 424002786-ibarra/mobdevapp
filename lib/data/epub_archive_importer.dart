import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter/material.dart';
import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as html_parser;
import 'package:xml/xml.dart' as xml;

import 'book.dart';

Future<Book> importEpubArchive(
  Uint8List bytes, {
  required String fallbackTitle,
  required Color coverColor,
}) async {
  final archive = ZipDecoder().decodeBytes(bytes);
  return _EpubArchiveImporter(archive).readBook(
    fallbackTitle: fallbackTitle,
    coverColor: coverColor,
  );
}

class _ManifestItem {
  const _ManifestItem({
    required this.id,
    required this.href,
    required this.mediaType,
    required this.properties,
    required this.resolvedPath,
  });

  final String id;
  final String href;
  final String? mediaType;
  final Set<String> properties;
  final String? resolvedPath;
}

class _ArchiveFileIndex {
  _ArchiveFileIndex(Archive archive) {
    for (final file in archive.files) {
      if (!file.isFile) continue;
      final path = _normalizeArchiveName(file.name);
      if (path.isEmpty) continue;
      _exact.putIfAbsent(path, () => file);
      _caseInsensitive.putIfAbsent(path.toLowerCase(), () => file);
    }
  }

  final Map<String, ArchiveFile> _exact = {};
  final Map<String, ArchiveFile> _caseInsensitive = {};

  ArchiveFile? find(String path) =>
      _exact[path] ?? _caseInsensitive[path.toLowerCase()];
}

class _EpubArchiveImporter {
  _EpubArchiveImporter(Archive archive) : _files = _ArchiveFileIndex(archive);

  final _ArchiveFileIndex _files;
  final Map<String, EpubImageResource> _imageResources = {};
  final Map<String, String> _manifestMimeTypes = {};
  int _inlineImageIndex = 0;

  Book readBook({
    required String fallbackTitle,
    required Color coverColor,
  }) {
    const containerPath = 'META-INF/container.xml';
    final containerFile = _requireFile(containerPath, containerPath);
    final container = _parseXml(_fileBytes(containerFile), containerPath);
    final rootfiles = container.descendants
        .whereType<xml.XmlElement>()
        .where((element) => element.name.local.toLowerCase() == 'rootfile')
        .toList();
    final rootfile = rootfiles.firstWhere(
      (element) => (element.getAttribute('full-path') ?? '').trim().isNotEmpty,
      orElse: () => throw const FormatException(
        'The EPUB container does not declare a package document.',
      ),
    );
    final originalPackagePath = rootfile.getAttribute('full-path')!.trim();
    final packagePath = _normalizeArchiveName(
      Uri.decodeComponent(originalPackagePath),
    );
    final packageFile = _requireFile(originalPackagePath, packagePath);
    final packageDocument = _parseXml(_fileBytes(packageFile), packagePath);
    final package = _firstElement(packageDocument, 'package');
    if (package == null) {
      throw FormatException(
        'The EPUB package document "$packagePath" has no package element.',
      );
    }

    final version = package.getAttribute('version')?.trim() ?? '';
    if (!(version.startsWith('2.') || version.startsWith('3.'))) {
      throw FormatException('Unsupported EPUB version "$version".');
    }

    final metadata = _childElement(package, 'metadata');
    final manifestElement = _childElement(package, 'manifest');
    final spineElement = _childElement(package, 'spine');
    if (metadata == null || manifestElement == null || spineElement == null) {
      throw const FormatException(
        'The EPUB package is missing required metadata, manifest, or spine.',
      );
    }

    final manifestById = _readManifest(manifestElement, packagePath);
    final navigationTitles = _readNavigationTitles(
      manifestById.values.toList(),
    );
    final chapters = <Chapter>[];
    final spineItems = spineElement.childElements.where(
      (element) => element.name.local.toLowerCase() == 'itemref',
    );

    for (final spineItem in spineItems) {
      if ((spineItem.getAttribute('linear') ?? '').toLowerCase() == 'no') {
        continue;
      }

      final idRef = spineItem.getAttribute('idref')?.trim() ?? '';
      if (idRef.isEmpty) {
        throw const FormatException('An EPUB spine entry has no idref.');
      }
      final manifestItem = manifestById[idRef];
      if (manifestItem == null) {
        throw FormatException(
          'The EPUB spine references missing manifest item "$idRef".',
        );
      }
      if (!_isReadableSpineItem(manifestItem.mediaType)) {
        debugPrint(
          'Skipping unsupported EPUB spine resource "${manifestItem.href}" '
          '(${manifestItem.mediaType ?? 'unknown media type'}).',
        );
        continue;
      }

      final chapterPath = manifestItem.resolvedPath;
      if (chapterPath == null) {
        throw FormatException(
          'The EPUB chapter path "${manifestItem.href}" is invalid.',
        );
      }
      final chapterFile = _requireFile(manifestItem.href, chapterPath);
      final content = utf8.decode(_fileBytes(chapterFile), allowMalformed: true);
      final document = html_parser.parse(content);
      final body = document.body;
      if (body == null) {
        throw FormatException(
          'The EPUB chapter "${manifestItem.href}" has no readable body.',
        );
      }

      final stylesheetImages = _readStylesheetImages(document, chapterPath);
      final text = _extractHtmlText(body, chapterPath);
      final chapterBody = [
        text,
        ...stylesheetImages,
      ].where((part) => part.isNotEmpty).join('\n\n');

      final heading = document.querySelector('h1, h2, h3')?.text.trim();
      final navigationTitle =
          navigationTitles[chapterPath.toLowerCase()]?.trim();
      final title = navigationTitle?.isNotEmpty == true
          ? navigationTitle!
          : heading?.isNotEmpty == true
              ? heading!
              : 'Chapter ${chapters.length + 1}';
      chapters.add(Chapter(title: title, body: _normalizeText(chapterBody)));
    }

    if (chapters.isEmpty) {
      throw const FormatException(
        'This EPUB does not contain readable chapters in its spine.',
      );
    }

    final coverBytes = _readCover(packagePath, package, metadata, manifestById);
    final title = _firstChildText(metadata, 'title');
    final author = _firstChildText(metadata, 'creator');
    return Book(
      title: title.isEmpty ? fallbackTitle : title,
      author: author.isEmpty ? 'Unknown author' : author,
      color: coverColor,
      chapters: chapters,
      coverBytes: coverBytes,
      imageResources: Map.unmodifiable(_imageResources),
    );
  }

  Map<String, _ManifestItem> _readManifest(
    xml.XmlElement manifest,
    String packagePath,
  ) {
    final result = <String, _ManifestItem>{};
    for (final element in manifest.childElements) {
      if (element.name.local.toLowerCase() != 'item') continue;
      final id = element.getAttribute('id')?.trim() ?? '';
      final href = element.getAttribute('href')?.trim() ?? '';
      if (id.isEmpty || href.isEmpty) {
        debugPrint('Skipping malformed optional EPUB manifest item: $element');
        continue;
      }
      if (result.containsKey(id)) {
        throw FormatException('The EPUB manifest repeats item id "$id".');
      }

      String? resolvedPath;
      try {
        resolvedPath = _resolveArchiveHref(packagePath, href);
      } on FormatException catch (error) {
        debugPrint(
          'Invalid optional EPUB resource "$href": ${error.message}',
        );
      }

      final mediaType = element.getAttribute('media-type')?.trim();
      final properties = (element.getAttribute('properties') ?? '')
          .split(RegExp(r'\s+'))
          .where((property) => property.isNotEmpty)
          .toSet();
      final item = _ManifestItem(
        id: id,
        href: href,
        mediaType: mediaType,
        properties: properties,
        resolvedPath: resolvedPath,
      );
      result[id] = item;

      if (resolvedPath == null) continue;
      if (mediaType != null && mediaType.isNotEmpty) {
        _manifestMimeTypes[resolvedPath.toLowerCase()] = mediaType;
      }
      if (_files.find(resolvedPath) == null) {
        _logMissingResource(href, resolvedPath);
      }
    }
    if (result.isEmpty) {
      throw const FormatException('The EPUB manifest contains no items.');
    }
    return result;
  }

  Map<String, String> _readNavigationTitles(List<_ManifestItem> manifest) {
    final titles = <String, String>{};
    final navigationItems = manifest.where(
      (item) =>
          item.properties.contains('nav') ||
          item.mediaType?.toLowerCase() == 'application/x-dtbncx+xml',
    );
    for (final item in navigationItems) {
      final path = item.resolvedPath;
      if (path == null) continue;
      final file = _files.find(path);
      if (file == null) continue;

      try {
        final document = _parseXml(_fileBytes(file), path);
        if (item.mediaType?.toLowerCase() == 'application/x-dtbncx+xml') {
          for (final point in document.descendants
              .whereType<xml.XmlElement>()
              .where((element) => element.name.local == 'navPoint')) {
            final source = _descendantElement(point, 'content')
                ?.getAttribute('src');
            final label =
                _descendantElement(point, 'navLabel')?.innerText.trim() ?? '';
            _addNavigationTitle(titles, path, source, label);
          }
        } else {
          for (final anchor in document.descendants
              .whereType<xml.XmlElement>()
              .where((element) => element.name.local == 'a')) {
            _addNavigationTitle(
              titles,
              path,
              anchor.getAttribute('href'),
              anchor.innerText.trim(),
            );
          }
        }
      } on Object catch (error) {
        debugPrint('Ignoring unreadable optional EPUB navigation "$path": $error');
      }
    }
    return titles;
  }

  void _addNavigationTitle(
    Map<String, String> titles,
    String navigationPath,
    String? href,
    String title,
  ) {
    if (href == null || href.trim().isEmpty || title.isEmpty) return;
    try {
      final path = _resolveArchiveHref(navigationPath, href);
      if (path != null) titles.putIfAbsent(path.toLowerCase(), () => title);
    } on FormatException catch (error) {
      debugPrint(
        'Ignoring invalid EPUB navigation target "$href": ${error.message}',
      );
    }
  }

  List<String> _readStylesheetImages(dom.Document document, String documentPath) {
    final markers = <String>[];
    final visitedStylesheets = <String>{};

    for (final link in document.querySelectorAll('link[href]')) {
      final rel = (link.attributes['rel'] ?? '')
          .toLowerCase()
          .split(RegExp(r'\s+'));
      if (!rel.contains('stylesheet')) continue;
      final href = link.attributes['href'];
      if (href == null) continue;
      final path = _resolveOptionalHref(documentPath, href);
      if (path == null) continue;
      markers.addAll(_readStylesheetFile(path, href, visitedStylesheets));
    }

    for (final style in document.querySelectorAll('style')) {
      markers.addAll(_readCssImages(style.text, documentPath, visitedStylesheets));
    }
    return markers.toSet().toList();
  }

  List<String> _readStylesheetFile(
    String path,
    String originalPath,
    Set<String> visited,
  ) {
    final key = path.toLowerCase();
    if (!visited.add(key)) return const [];
    final file = _files.find(path);
    if (file == null) {
      _logMissingResource(originalPath, path);
      return const [];
    }
    final css = utf8.decode(_fileBytes(file), allowMalformed: true);
    return _readCssImages(css, path, visited);
  }

  List<String> _readCssImages(
    String css,
    String cssPath,
    Set<String> visited,
  ) {
    final markers = <String>[];
    for (final reference in _cssReferences(css)) {
      if (_looksLikeStylesheet(reference)) {
        final path = _resolveOptionalHref(cssPath, reference);
        if (path != null) {
          markers.addAll(_readStylesheetFile(path, reference, visited));
        }
        continue;
      }
      final key = _storeImage(reference, cssPath);
      if (key != null) markers.add(epubImageMarker(key));
    }
    return markers;
  }

  String _extractHtmlText(dom.Element body, String documentPath) {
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

    String extract(dom.Node node) {
      if (node is! dom.Element) {
        return node.nodeType == dom.Node.TEXT_NODE
            ? node.textContent() ?? ''
            : '';
      }
      final tag = node.localName?.toLowerCase();
      if (tag == 'br') return '\n';
      if (tag == null || ignoredTags.contains(tag)) return '';
      if (tag == 'source') return '';
      if (tag == 'img') {
        final references = <String>[
          if (node.attributes['src'] case final src? when src.isNotEmpty) src,
          ..._srcSetCandidates(node.attributes['srcset'] ?? ''),
        ];
        for (final reference in references) {
          final key = _storeImage(reference, documentPath);
          if (key != null) {
            final alt = node.attributes['alt']?.trim() ?? '';
            return '\n\n${epubImageMarker(key)}\n\n'
                '${alt.isEmpty ? '' : '$alt\n'}';
          }
        }
        return ' ${node.attributes['alt'] ?? ''} ';
      }
      if (tag == 'svg') {
        final key = 'inline-svg-${_inlineImageIndex++}';
        _imageResources[key] = EpubImageResource.fromBytes(
          'image/svg+xml',
          utf8.encode(node.outerHtml),
        );
        return '\n\n${epubImageMarker(key)}\n\n';
      }

      final content = node.nodes.map(extract).join();
      final styleReferences = _cssReferences(node.attributes['style'] ?? '');
      final background = node.attributes['background'];
      if (background != null && background.isNotEmpty) {
        styleReferences.add(background);
      }
      final styleImages = <String>[];
      for (final reference in styleReferences) {
        final key = _storeImage(reference, documentPath);
        if (key != null) styleImages.add(epubImageMarker(key));
      }
      final result = '$content${styleImages.map((image) => '\n\n$image\n\n').join()}';
      return blockTags.contains(tag) ? '\n$result\n' : result;
    }

    final text = extract(body);
    return _normalizeText(text);
  }

  Uint8List? _readCover(
    String packagePath,
    xml.XmlElement package,
    xml.XmlElement metadata,
    Map<String, _ManifestItem> manifest,
  ) {
    String? coverHref;
    for (final item in manifest.values) {
      if (item.properties.contains('cover-image')) {
        coverHref = item.href;
        break;
      }
    }

    if (coverHref == null) {
      final coverMeta = metadata.childElements.where(
        (element) => element.name.local.toLowerCase() == 'meta',
      );
      for (final meta in coverMeta) {
        if ((meta.getAttribute('name') ?? '').toLowerCase() == 'cover') {
          final coverId = meta.getAttribute('content');
          coverHref = manifest[coverId]?.href;
          if (coverHref != null) break;
        }
      }
    }

    if (coverHref == null) {
      final guide = _childElement(package, 'guide');
      final coverReference = guide?.childElements.where(
        (element) =>
            element.name.local.toLowerCase() == 'reference' &&
            (element.getAttribute('type') ?? '').toLowerCase() == 'cover',
      );
      if (coverReference != null && coverReference.isNotEmpty) {
        coverHref = coverReference.first.getAttribute('href');
      }
    }
    if (coverHref == null || coverHref.isEmpty) return null;

    final key = _storeImage(coverHref, packagePath);
    final image = key == null ? null : _imageResources[key];
    return image == null ? null : Uint8List.fromList(base64Decode(image.base64Data));
  }

  String? _storeImage(String originalPath, String baseFilePath) {
    final reference = originalPath.trim();
    if (reference.isEmpty) return null;
    if (reference.toLowerCase().startsWith('data:')) {
      return _storeDataImage(reference);
    }

    final resolvedPath = _resolveOptionalHref(baseFilePath, reference);
    if (resolvedPath == null) return null;
    final file = _files.find(resolvedPath);
    if (file == null) {
      _logMissingResource(reference, resolvedPath);
      return null;
    }

    final bytes = _fileBytes(file);
    final mimeType = _imageMimeType(file.name, bytes);
    if (mimeType == null) return null;

    final key = _normalizeArchiveName(file.name);
    _imageResources.putIfAbsent(
      key,
      () => EpubImageResource.fromBytes(mimeType, bytes),
    );
    return key;
  }

  String? _storeDataImage(String dataUri) {
    final match = RegExp(
      r'^data:(image/[a-z0-9.+-]+);base64,([a-z0-9+/=_-]+)$',
      caseSensitive: false,
    ).firstMatch(dataUri);
    if (match == null) return null;
    try {
      final key = 'inline-image-${_inlineImageIndex++}';
      _imageResources[key] = EpubImageResource(
        mimeType: match.group(1)!.toLowerCase(),
        base64Data: match.group(2)!,
      );
      return key;
    } on FormatException catch (error) {
      debugPrint('Invalid EPUB data image: $error');
      return null;
    }
  }

  String? _imageMimeType(String archivePath, List<int> bytes) {
    final normalizedPath = _normalizeArchiveName(archivePath).toLowerCase();
    final declared = _manifestMimeTypes[normalizedPath]?.toLowerCase();
    if (declared != null && declared.startsWith('image/')) return declared;

    final extension = normalizedPath.split('.').last;
    const mimeTypes = {
      'avif': 'image/avif',
      'bmp': 'image/bmp',
      'gif': 'image/gif',
      'ico': 'image/x-icon',
      'jpeg': 'image/jpeg',
      'jpg': 'image/jpeg',
      'png': 'image/png',
      'svg': 'image/svg+xml',
      'tif': 'image/tiff',
      'tiff': 'image/tiff',
      'webp': 'image/webp',
    };
    final byExtension = mimeTypes[extension];
    if (byExtension != null) return byExtension;
    return _sniffImageMimeType(bytes);
  }

  String? _sniffImageMimeType(List<int> bytes) {
    if (bytes.length >= 8 &&
        bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4E &&
        bytes[3] == 0x47) {
      return 'image/png';
    }
    if (bytes.length >= 3 &&
        bytes[0] == 0xFF &&
        bytes[1] == 0xD8 &&
        bytes[2] == 0xFF) {
      return 'image/jpeg';
    }
    if (bytes.length >= 6 &&
        (String.fromCharCodes(bytes.take(6)) == 'GIF87a' ||
            String.fromCharCodes(bytes.take(6)) == 'GIF89a')) {
      return 'image/gif';
    }
    if (bytes.length >= 12 &&
        String.fromCharCodes(bytes.sublist(0, 4)) == 'RIFF' &&
        String.fromCharCodes(bytes.sublist(8, 12)) == 'WEBP') {
      return 'image/webp';
    }
    if (bytes.length >= 2 && bytes[0] == 0x42 && bytes[1] == 0x4D) {
      return 'image/bmp';
    }
    final prefix = utf8.decode(bytes.take(512).toList(), allowMalformed: true);
    if (RegExp(r'<svg(?:\s|>)', caseSensitive: false).hasMatch(prefix)) {
      return 'image/svg+xml';
    }
    return null;
  }

  bool _isReadableSpineItem(String? mediaType) {
    final type = mediaType?.toLowerCase() ?? '';
    return type == 'application/xhtml+xml' ||
        type == 'text/html' ||
        type == 'text/x-oeb1-document' ||
        type == 'application/xml' ||
        type == 'text/xml' ||
        type == 'application/x-dtbook+xml';
  }

  ArchiveFile _requireFile(String originalPath, String resolvedPath) {
    final file = _files.find(resolvedPath);
    if (file == null || file.content == null) {
      _logMissingResource(originalPath, resolvedPath);
      throw FormatException(
        'Required EPUB resource "$originalPath" was not found '
        '(resolved path "$resolvedPath").',
      );
    }
    return file;
  }

  void _logMissingResource(String originalPath, String resolvedPath) {
    debugPrint(
      'Missing EPUB resource: "$originalPath" resolved to "$resolvedPath".',
    );
  }

  Uint8List _fileBytes(ArchiveFile file) {
    final content = file.content;
    if (content is Uint8List) return content;
    if (content is List<int>) return Uint8List.fromList(content);
    throw FormatException('EPUB archive entry "${file.name}" has no file data.');
  }

  xml.XmlDocument _parseXml(List<int> bytes, String path) {
    try {
      return xml.XmlDocument.parse(utf8.decode(bytes));
    } on Object catch (error) {
      throw FormatException('Invalid XML in EPUB resource "$path": $error');
    }
  }

  String? _resolveOptionalHref(String baseFilePath, String href) {
    try {
      return _resolveArchiveHref(baseFilePath, href);
    } on FormatException catch (error) {
      debugPrint(
        'Invalid optional EPUB resource "$href" relative to "$baseFilePath": '
        '${error.message}',
      );
      return null;
    }
  }
}

xml.XmlElement? _firstElement(xml.XmlDocument document, String name) {
  for (final element in document.descendants.whereType<xml.XmlElement>()) {
    if (element.name.local.toLowerCase() == name) return element;
  }
  return null;
}

xml.XmlElement? _childElement(xml.XmlElement parent, String name) {
  for (final element in parent.childElements) {
    if (element.name.local.toLowerCase() == name) return element;
  }
  return null;
}

xml.XmlElement? _descendantElement(xml.XmlElement parent, String name) {
  for (final element in parent.descendants.whereType<xml.XmlElement>()) {
    if (element.name.local.toLowerCase() == name) return element;
  }
  return null;
}

String _firstChildText(xml.XmlElement parent, String name) =>
    _childElement(parent, name)?.innerText.trim() ?? '';

String? _resolveArchiveHref(String baseFilePath, String href) {
  final reference = href.trim();
  if (reference.isEmpty ||
      reference.startsWith('//') ||
      RegExp(r'^[a-z][a-z0-9+.-]*:', caseSensitive: false)
          .hasMatch(reference)) {
    return null;
  }

  final withoutFragment = reference.split('#').first;
  final withoutQuery = withoutFragment.split('?').first;
  if (withoutQuery.isEmpty) return null;
  final decoded = Uri.decodeComponent(withoutQuery).replaceAll('\\', '/');
  final combined = decoded.startsWith('/')
      ? decoded
      : '${_directoryOf(baseFilePath)}$decoded';
  return _normalizeArchiveName(combined);
}

String _directoryOf(String path) {
  final index = path.lastIndexOf('/');
  return index < 0 ? '' : path.substring(0, index + 1);
}

String _normalizeArchiveName(String path) {
  final segments = <String>[];
  for (final segment in path.replaceAll('\\', '/').split('/')) {
    if (segment.isEmpty || segment == '.') continue;
    if (segment == '..') {
      if (segments.isEmpty) {
        throw const FormatException('EPUB path escapes the archive root.');
      }
      segments.removeLast();
    } else {
      segments.add(segment);
    }
  }
  return segments.join('/');
}

List<String> _cssReferences(String css) {
  final references = <String>[];
  final urlPattern = RegExp(
    r'''url\(\s*(?:"([^"]*)"|'([^']*)'|([^)]*?))\s*\)''',
    caseSensitive: false,
  );
  for (final match in urlPattern.allMatches(css)) {
    final value = (match.group(1) ?? match.group(2) ?? match.group(3) ?? '')
        .trim();
    if (value.isNotEmpty) references.add(value);
  }
  final importPattern = RegExp(
    r'''@import\s+(?:"([^"]+)"|'([^']+)')''',
    caseSensitive: false,
  );
  for (final match in importPattern.allMatches(css)) {
    final value = (match.group(1) ?? match.group(2) ?? '').trim();
    if (value.isNotEmpty) references.add(value);
  }
  return references;
}

bool _looksLikeStylesheet(String reference) =>
    Uri.tryParse(reference)?.path.toLowerCase().endsWith('.css') ?? false;

List<String> _srcSetCandidates(String srcset) {
  if (srcset.trim().isEmpty) return const [];
  final dataUri = RegExp(
    r'^\s*(data:image/[^\s,]+,[^\s]+)',
    caseSensitive: false,
  ).firstMatch(srcset);
  if (dataUri != null) return [dataUri.group(1)!];
  return srcset
      .split(',')
      .map((candidate) => candidate.trim().split(RegExp(r'\s+')).first)
      .where((candidate) => candidate.isNotEmpty)
      .toList();
}

String _normalizeText(String text) => text
    .replaceAll(RegExp(r'[ \t]*\n[ \t]*'), '\n')
    .replaceAll(RegExp(r'\n{3,}'), '\n\n')
    .trim();
