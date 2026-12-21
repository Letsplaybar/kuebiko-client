import '../../json.dart';

/// A title of the own collection that fits a book (#48): a series or a book without a series.
class BookSuggestion {
  const BookSuggestion({required this.isSeries, required this.id, required this.name, this.libraryId});

  final bool isSeries;
  final int id;
  final String name;
  final int? libraryId;

  factory BookSuggestion.fromJson(Map json) => BookSuggestion(
        isSeries: json['type'] == 'series',
        id: toInt(json['id']) ?? 0,
        name: json['name']?.toString() ?? '',
        libraryId: json['library'] is Map ? toInt((json['library'] as Map)['id']) : null,
      );
}
