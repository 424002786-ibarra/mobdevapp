import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../data/book.dart';
import '../data/library.dart';
import '../theme/app_theme.dart';

class _FontOption {
  const _FontOption(this.label, this.family, this.fallback);

  final String label;
  final String family;
  final List<String> fallback;
}

const _fonts = [
  _FontOption('Serif', 'Georgia', ['Times New Roman', 'Noto Serif', 'serif']),
  _FontOption('Sans', 'Roboto', ['Helvetica', 'Arial', 'sans-serif']),
  _FontOption('Mono', 'Courier New', ['Roboto Mono', 'monospace']),
];

const _pageColors = [
  Color(0xFFFCFCFC),
  Color(0xFFD9DADD),
  Color(0xFFF3E4CC),
  Color(0xFFD3EBDD),
  Color(0xFFF0D6DC),
  Color(0xFFD5DDFF),
];

const _darkBackground = Color(0xFF16181C);
const _darkText = Color(0xFFE3E5E8);

/// Holds the display preferences that can be changed in the reader.
class ReaderSettings extends ChangeNotifier {
  int font = 0;
  double scale = 1.0;
  double spacing = 1.0;
  double brightness = 1.0;
  int theme = 0;
  bool dark = false;

  /// Applies a preference change and tells the reader to rebuild.
  void update(VoidCallback change) {
    change();
    notifyListeners();
  }
}

/// Keeps setting values within range and rounds them to one decimal place.
double _step(double value, double delta, double min, double max) =>
    (((value + delta).clamp(min, max)) * 10).round() / 10;

/// Displays a book with page navigation, search, bookmarks, and reading options.
class ReaderScreen extends StatefulWidget {
  const ReaderScreen({super.key, required this.book});

  final Book book;

  @override
  State<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends State<ReaderScreen> {
  final _settings = ReaderSettings();
  late final PageController _controller;
  late int _page;

  Book get _book => widget.book;

  @override
  void initState() {
    super.initState();
    final total = _book.pages.length;
    _page = _book.lastPage.clamp(0, total - 1);
    _book.started = true;
    _controller = PageController(initialPage: _page);
  }

  @override
  void dispose() {
    _controller.dispose();
    _settings.dispose();
    _book.clearEpubImageCache();
    super.dispose();
  }

  void _jumpTo(int index) {
    final total = _book.pages.length;
    _controller.jumpToPage(index.clamp(0, total - 1));
  }

  void _animateTo(int index) {
    final total = _book.pages.length;
    if (index < 0 || index >= total) return;
    _controller.animateToPage(
      index,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  /// Saves the current page and bookmarks without rewriting the book content.
  void _toggleBookmark() {
    setState(() {
      if (!_book.bookmarks.remove(_page)) {
        _book.bookmarks.add(_page);
        _snack('Bookmarked page ${_page + 1}.');
      } else {
        _snack('Bookmark removed.');
      }
    });
    unawaited(_saveProgress());
  }

  /// Stores the current page and bookmarks without rewriting chapter text.
  Future<void> _saveProgress() async {
    if (_book.persistenceId == null) return;
    try {
      await Library.instance.persistProgress();
    } catch (error) {
      if (mounted) _snack('Could not save reading progress: $error');
    }
  }

  /// Searches the book's pages and jumps to the next matching result.
  Future<void> _openSearch() async {
    final query = await showDialog<String>(
      context: context,
      builder: (_) => const _SearchDialog(),
    );
    if (query == null || query.trim().isEmpty) return;

    final needle = query.trim().toLowerCase();
    final pages = _book.pages;
    for (var i = 1; i <= pages.length; i++) {
      final index = (_page + i) % pages.length;
      if (pages[index].paragraphs.join(' ').toLowerCase().contains(needle)) {
        _jumpTo(index);
        _snack('Found on page ${index + 1}.');
        return;
      }
    }
    _snack('"${query.trim()}" was not found.');
  }

  /// Lists the book's chapters and jumps to the selected chapter.
  void _openChapters() {
    showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Text(
                'Chapters',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
            ),
            for (var i = 0; i < _book.chapters.length; i++)
              ListTile(
                title: Text(_book.chapters[i].title),
                trailing: Text('p. ${_book.chapterStartPage(i) + 1}'),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  _jumpTo(_book.chapterStartPage(i));
                },
              ),
          ],
        ),
      ),
    );
  }

  /// Opens the sheet with font, spacing, brightness, and color controls.
  void _openSettings() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _SettingsSheet(settings: _settings),
    );
  }

  @override
  Widget build(BuildContext context) {
    final total = _book.pages.length;

    return ListenableBuilder(
      listenable: _settings,
      builder: (context, _) {
        final bg =
            _settings.dark ? _darkBackground : _pageColors[_settings.theme];
        final fg = _settings.dark ? _darkText : AppTheme.textDark;
        final barColor =
            _settings.dark ? const Color(0xFF23262B) : Colors.white;

        return Scaffold(
          backgroundColor: bg,
          body: SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Row(
                    children: [
                      IconButton(
                        tooltip: 'Back',
                        icon: Icon(Icons.arrow_back, color: fg),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                      Expanded(
                        child: Text(
                          _book.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                            color: fg,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Search in book',
                        icon: Icon(Icons.search, color: fg),
                        onPressed: _openSearch,
                      ),
                      IconButton(
                        tooltip: 'Reading settings',
                        icon: Icon(Icons.text_fields, color: fg),
                        onPressed: _openSettings,
                      ),
                      IconButton(
                        tooltip: 'Chapters',
                        icon: Icon(Icons.format_list_bulleted, color: fg),
                        onPressed: _openChapters,
                      ),
                      IconButton(
                        tooltip: 'Bookmark',
                        icon: Icon(
                          _book.bookmarks.contains(_page)
                              ? Icons.bookmark
                              : Icons.bookmark_border,
                          color: fg,
                        ),
                        onPressed: _toggleBookmark,
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Stack(
                    children: [
                      PageView.builder(
                        controller: _controller,
                        itemCount: total,
                        onPageChanged: (i) {
                          setState(() {
                            _page = i;
                            _book.lastPage = i;
                          });
                          unawaited(_saveProgress());
                        },
                        itemBuilder: (_, i) => _buildPage(i, fg),
                      ),
                      // This transparent layer dims the page to match the brightness setting.
                      Positioned.fill(
                        child: IgnorePointer(
                          child: ColoredBox(
                            color: Color.fromRGBO(
                              0,
                              0,
                              0,
                              (1 - _settings.brightness) * 0.6,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                // Keep page jumping and the current page count together at the bottom.
                Container(
                  color: barColor,
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (total > 1)
                        Slider(
                          value: _page.toDouble(),
                          min: 0,
                          max: (total - 1).toDouble(),
                          divisions: total - 1,
                          onChanged: (v) => _jumpTo(v.round()),
                        ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          IconButton(
                            tooltip: 'Previous page',
                            icon: Icon(Icons.chevron_left, color: fg),
                            onPressed: () => _animateTo(_page - 1),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            child: Text(
                              '${_page + 1}/$total',
                              style: TextStyle(fontSize: 15, color: fg),
                            ),
                          ),
                          IconButton(
                            tooltip: 'Next page',
                            icon: Icon(Icons.chevron_right, color: fg),
                            onPressed: () => _animateTo(_page + 1),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// Builds one page, including the book details and chapter heading when needed.
  Widget _buildPage(int index, Color fg) {
    final page = _book.pages[index];
    final font = _fonts[_settings.font];
    final bodyStyle = TextStyle(
      fontSize: 17 * _settings.scale,
      height: 1.5 * _settings.spacing,
      color: fg,
      fontFamily: font.family,
      fontFamilyFallback: font.fallback,
    );

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (index == 0) ...[
            if (_book.coverBytes != null) ...[
              Center(
                child: Image.memory(
                  _book.coverBytes!,
                  width: 160,
                  height: 220,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => const Icon(
                    Icons.menu_book,
                    size: 96,
                    color: AppTheme.primary,
                  ),
                ),
              ),
              const SizedBox(height: 24),
            ],
            Text(
              _book.title,
              style: TextStyle(
                fontSize: 30,
                fontWeight: FontWeight.w700,
                color: fg,
              ),
            ),
            const SizedBox(height: 6),
            Text('by ${_book.author}',
                style: TextStyle(fontSize: 16, color: fg)),
            const SizedBox(height: 32),
          ],
          if (page.isChapterStart) ...[
            Text(
              _book.chapters[page.chapterIndex].title,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: fg,
              ),
            ),
            const SizedBox(height: 16),
          ],
          for (final paragraph in page.paragraphs)
            _buildParagraph(paragraph, bodyStyle),
        ],
      ),
    );
  }

  Widget _buildParagraph(String paragraph, TextStyle bodyStyle) {
    final imageKey = epubImageKeyFromMarker(paragraph);
    if (imageKey == null) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: SelectableText('\u2003\u2003$paragraph', style: bodyStyle),
      );
    }

    final resource = _book.imageResources[imageKey];
    final bytes = _book.epubImageBytes(imageKey);
    if (resource == null || bytes == null) return const SizedBox.shrink();

    final availableWidth = MediaQuery.sizeOf(context).width - 48;
    final pixelRatio = MediaQuery.devicePixelRatioOf(context);
    final cacheWidth = (availableWidth * pixelRatio).round();
    final isSvg = resource.mimeType.toLowerCase() == 'image/svg+xml';
    final image = isSvg
        ? SvgPicture.memory(
            bytes,
            width: availableWidth,
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) {
              debugPrint('Could not render EPUB image "$imageKey": $error');
              return const Icon(Icons.broken_image_outlined);
            },
          )
        : Image.memory(
            bytes,
            width: double.infinity,
            cacheWidth: cacheWidth > 0 ? cacheWidth : null,
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) {
              debugPrint('Could not render EPUB image "$imageKey": $error');
              return const Icon(Icons.broken_image_outlined);
            },
          );
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Center(child: image),
    );
  }
}

/// Shows the reader's appearance controls in a scrollable bottom sheet.
class _SettingsSheet extends StatelessWidget {
  const _SettingsSheet({required this.settings});

  final ReaderSettings settings;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
        child: ListenableBuilder(
          listenable: settings,
          builder: (context, _) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Text',
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    for (var i = 0; i < _fonts.length; i++)
                      GestureDetector(
                        onTap: () => settings.update(() => settings.font = i),
                        child: Column(
                          children: [
                            Container(
                              width: 54,
                              height: 54,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: settings.font == i
                                      ? AppTheme.primary
                                      : AppTheme.textDark,
                                  width: settings.font == i ? 2.5 : 1,
                                ),
                              ),
                              child: Text(
                                'A',
                                style: TextStyle(
                                  fontSize: 24,
                                  fontFamily: _fonts[i].family,
                                  fontFamilyFallback: _fonts[i].fallback,
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(_fonts[i].label,
                                style: const TextStyle(fontSize: 12)),
                          ],
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _Stepper(
                      label: '${(settings.scale * 100).round()}%',
                      decreaseIcon: Icons.text_decrease,
                      increaseIcon: Icons.text_increase,
                      decreaseTooltip: 'Smaller text',
                      increaseTooltip: 'Larger text',
                      onDecrease: () => settings.update(() => settings.scale =
                          _step(settings.scale, -0.1, 0.8, 1.8)),
                      onIncrease: () => settings.update(() => settings.scale =
                          _step(settings.scale, 0.1, 0.8, 1.8)),
                    ),
                    _Stepper(
                      label: '${(settings.spacing * 100).round()}%',
                      decreaseIcon: Icons.format_indent_decrease,
                      increaseIcon: Icons.format_indent_increase,
                      decreaseTooltip: 'Tighter line spacing',
                      increaseTooltip: 'Wider line spacing',
                      onDecrease: () => settings.update(() => settings.spacing =
                          _step(settings.spacing, -0.1, 0.8, 1.6)),
                      onIncrease: () => settings.update(() => settings.spacing =
                          _step(settings.spacing, 0.1, 0.8, 1.6)),
                    ),
                  ],
                ),
                const Divider(height: 36),
                const Text('Light',
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                Row(
                  children: [
                    const Icon(Icons.brightness_low, size: 20),
                    Expanded(
                      child: Slider(
                        value: settings.brightness,
                        min: 0.3,
                        max: 1,
                        onChanged: (v) =>
                            settings.update(() => settings.brightness = v),
                      ),
                    ),
                    const Icon(Icons.brightness_high, size: 20),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    for (var i = 0; i < _pageColors.length; i++)
                      GestureDetector(
                        onTap: () => settings.update(() {
                          settings.theme = i;
                          settings.dark = false;
                        }),
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: _pageColors[i],
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: settings.theme == i && !settings.dark
                                  ? AppTheme.primary
                                  : Colors.black12,
                              width: settings.theme == i && !settings.dark
                                  ? 2.5
                                  : 1,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Expanded(
                      child: Text('Dark mode',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w600)),
                    ),
                    Checkbox(
                      value: settings.dark,
                      onChanged: (v) =>
                          settings.update(() => settings.dark = v ?? false),
                    ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Displays a value between decrease and increase controls.
class _Stepper extends StatelessWidget {
  const _Stepper({
    required this.label,
    required this.decreaseIcon,
    required this.increaseIcon,
    required this.decreaseTooltip,
    required this.increaseTooltip,
    required this.onDecrease,
    required this.onIncrease,
  });

  final String label;
  final IconData decreaseIcon;
  final IconData increaseIcon;
  final String decreaseTooltip;
  final String increaseTooltip;
  final VoidCallback onDecrease;
  final VoidCallback onIncrease;

  @override
  Widget build(BuildContext context) {
    Widget box(IconData icon, String tooltip, VoidCallback onTap) {
      return InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Tooltip(
          message: tooltip,
          child: Container(
            width: 42,
            height: 38,
            decoration: BoxDecoration(
              border: Border.all(color: AppTheme.textMuted),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 20),
          ),
        ),
      );
    }

    return Row(
      children: [
        box(decreaseIcon, decreaseTooltip, onDecrease),
        SizedBox(
          width: 52,
          child: Text(label, textAlign: TextAlign.center),
        ),
        box(increaseIcon, increaseTooltip, onIncrease),
      ],
    );
  }
}

/// Collects the search phrase entered by the reader.
class _SearchDialog extends StatefulWidget {
  const _SearchDialog();

  @override
  State<_SearchDialog> createState() => _SearchDialogState();
}

class _SearchDialogState extends State<_SearchDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Search in book'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        decoration: const InputDecoration(hintText: 'Word or phrase'),
        onSubmitted: (v) => Navigator.of(context).pop(v),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_controller.text),
          child: const Text('Find'),
        ),
      ],
    );
  }
}
