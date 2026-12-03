import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../data/book.dart';
import '../data/epub_importer.dart';
import '../data/library.dart';
import '../theme/app_theme.dart';
import 'reader_screen.dart';

/// Shows imported books and lets the reader add or open an EPUB.
class BookshelfScreen extends StatefulWidget {
  const BookshelfScreen({super.key});

  @override
  State<BookshelfScreen> createState() => _BookshelfScreenState();
}

class _BookshelfScreenState extends State<BookshelfScreen> {
  final _library = Library.instance;
  bool _isImporting = false;

  /// Picks an EPUB, extracts its contents, and saves it to the local library.
  Future<void> _importBook() async {
    if (_isImporting) return;
    setState(() => _isImporting = true);

    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['epub'],
        withData: true,
      );
      if (result == null || result.files.isEmpty) return;

      final file = result.files.single;
      final bytes = file.bytes;
      if (bytes == null) {
        throw const FormatException('Could not read the selected EPUB file.');
      }

      final filename = file.name;
      final fallbackTitle = filename.replaceFirst(
        RegExp(r'\.epub$', caseSensitive: false),
        '',
      );
      final book = await importEpub(
        bytes,
        fallbackTitle: fallbackTitle,
        coverColor: _library.nextCoverColor(),
      );
      if (!mounted) return;

      await _library.addImportedBook(book);
      if (!mounted) return;
      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('"${book.title}" imported successfully.')),
      );
    } catch (error, stackTrace) {
      debugPrint('Could not import selected EPUB: $error\n$stackTrace');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Could not import this EPUB. Check that the file is a valid EPUB 2 or EPUB 3 book and try again.',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _isImporting = false);
    }
  }

  /// Opens a book, then refreshes the shelf when the reader closes.
  Future<void> _openBook(Book book) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => ReaderScreen(book: book)),
    );
    if (mounted) setState(() {});
  }

  /// Confirms removal before deleting the book from local storage.
  Future<void> _deleteBook(Book book) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Remove book?'),
        content: Text('Remove "${book.title}" from your bookshelf?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (shouldDelete != true || !mounted) return;

    try {
      await _library.removeImportedBook(book);
      if (!mounted) return;
      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('"${book.title}" removed from your bookshelf.')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not remove "${book.title}": $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final importedBooks = _library.importedBooks;

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Bookshelf'),
        actions: [
          IconButton(
            tooltip: 'Import EPUB',
            onPressed: _isImporting ? null : _importBook,
            icon: const Icon(Icons.file_upload_outlined),
          ),
        ],
      ),
      body: importedBooks.isEmpty
          ? _EmptyBookshelf(
              isImporting: _isImporting,
              onImport: _importBook,
            )
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                FilledButton.icon(
                  onPressed: _isImporting ? null : _importBook,
                  icon: _isImporting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.file_upload_outlined),
                  label: Text(_isImporting ? 'Importing...' : 'Import EPUB'),
                ),
                const SizedBox(height: 20),
                for (final book in importedBooks)
                  Card(
                    child: ListTile(
                      // Use the EPUB cover when available, or a colored fallback.
                      leading: SizedBox(
                        width: 48,
                        height: 64,
                        child: book.coverBytes == null
                            ? ColoredBox(
                                color: book.color,
                                child: const Icon(
                                  Icons.menu_book,
                                  color: Colors.white,
                                ),
                              )
                            : Image.memory(
                                book.coverBytes!,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => ColoredBox(
                                  color: book.color,
                                  child: const Icon(
                                    Icons.menu_book,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                      ),
                      title: Text(book.title),
                      subtitle: Text(book.author),
                      trailing: IconButton(
                        tooltip: 'Delete ${book.title}',
                        onPressed: () => _deleteBook(book),
                        icon: Icon(
                          Icons.delete_outline,
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                      onTap: () => _openBook(book),
                    ),
                  ),
              ],
            ),
    );
  }
}

/// Explains how to import the first book when the library is empty.
class _EmptyBookshelf extends StatelessWidget {
  const _EmptyBookshelf({
    required this.isImporting,
    required this.onImport,
  });

  final bool isImporting;
  final VoidCallback onImport;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.menu_book_outlined,
              size: 72,
              color: AppTheme.primary,
            ),
            const SizedBox(height: 20),
            const Text(
              'Your bookshelf is empty',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w600,
                color: AppTheme.textDark,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            const Text(
              'Import an EPUB from your device to start reading.',
              style: TextStyle(color: AppTheme.textMuted),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: isImporting ? null : onImport,
              icon: isImporting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.file_upload_outlined),
              label: Text(isImporting ? 'Importing...' : 'Choose EPUB file'),
            ),
          ],
        ),
      ),
    );
  }
}
