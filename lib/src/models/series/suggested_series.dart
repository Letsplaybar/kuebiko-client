import '../../json.dart';

class SuggestedSeries {
  SuggestedSeries({required this.id, required this.name, this.libraryId, this.libraryName, required this.hasCover, required this.reason});

  final String id;
  final String name;
  final int? libraryId;
  final String? libraryName;
  final bool hasCover;

  /// `anilist` or `mangabaka` (recommended there) or `genres` (shared genres, author, type).
  final String reason;

  factory SuggestedSeries.fromJson(Map json) => SuggestedSeries(
    id: json['id'].toString(),
    name: json['name']?.toString() ?? '',
    libraryId: toInt((json['library'] as Map?)?['id']),
    libraryName: (json['library'] as Map?)?['name']?.toString(),
    hasCover: json['cover'] == true,
    reason: json['reason']?.toString() ?? '',
  );
}
