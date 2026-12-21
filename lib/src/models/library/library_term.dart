import '../../json.dart';

/// A genre or tag of a library (#55) with the series and the books without a series that have it.
class LibraryTerm {
  const LibraryTerm({required this.name, required this.key, required this.seriesIds, required this.bookIds});

  /// The spelling used most.
  final String name;

  /// Tells terms apart: lower case, words separated by one space.
  final String key;
  final List<int> seriesIds;

  /// Books without a series.
  final List<int> bookIds;

  factory LibraryTerm.fromJson(Map json) => LibraryTerm(
        name: json['name']?.toString() ?? '',
        key: json['key']?.toString() ?? '',
        seriesIds: ((json['series'] as List?) ?? const []).map(toInt).whereType<int>().toList(),
        bookIds: ((json['books'] as List?) ?? const []).map(toInt).whereType<int>().toList(),
      );
}
