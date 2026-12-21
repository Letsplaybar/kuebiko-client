import '../../json.dart';
import 'library_term.dart';

/// The genres and tags of a library (#55), and the works without any.
class LibraryTerms {
  const LibraryTerms({
    required this.genres,
    required this.tags,
    required this.unassignedSeriesIds,
    required this.unassignedBookIds,
  });

  static const empty = LibraryTerms(genres: [], tags: [], unassignedSeriesIds: [], unassignedBookIds: []);

  final List<LibraryTerm> genres;
  final List<LibraryTerm> tags;
  final List<int> unassignedSeriesIds;
  final List<int> unassignedBookIds;

  factory LibraryTerms.fromJson(Map json) {
    List<LibraryTerm> terms(Object? list) => [for (final term in (list as List? ?? const [])) LibraryTerm.fromJson(term as Map)];
    final unassigned = json['unassigned'] is Map ? json['unassigned'] as Map : const {};
    return LibraryTerms(
      genres: terms(json['genres']),
      tags: terms(json['tags']),
      unassignedSeriesIds: ((unassigned['series'] as List?) ?? const []).map(toInt).whereType<int>().toList(),
      unassignedBookIds: ((unassigned['books'] as List?) ?? const []).map(toInt).whereType<int>().toList(),
    );
  }
}
