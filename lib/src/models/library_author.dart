import '../json.dart';

/// An author of a library (#54) with the series and the books without a series they wrote.
class LibraryAuthor {
  const LibraryAuthor({
    required this.name,
    required this.key,
    required this.seriesIds,
    required this.bookIds,
    required this.bookCount,
  });

  /// `null` for books without an author.
  final String? name;

  /// Tells authors apart; spellings of one person share it. Empty for books without an author.
  final String key;
  final List<int> seriesIds;

  /// Books without a series.
  final List<int> bookIds;

  /// All books, also those in series.
  final int bookCount;

  factory LibraryAuthor.fromJson(Map json) => LibraryAuthor(
        name: json['name']?.toString(),
        key: json['key']?.toString() ?? '',
        seriesIds: ((json['series'] as List?) ?? const []).map(toInt).whereType<int>().toList(),
        bookIds: ((json['books'] as List?) ?? const []).map(toInt).whereType<int>().toList(),
        bookCount: toInt(json['book_count']) ?? 0,
      );
}
