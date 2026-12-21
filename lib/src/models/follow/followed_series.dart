import '../../json.dart';
import 'series_follow.dart';
import 'follows.dart';

/// A series the user follows, from [Follows.list].
class FollowedSeries {
  const FollowedSeries({required this.seriesId, required this.name, this.libraryId, this.libraryName, this.hasCover = false, required this.follow});

  final int seriesId;
  final String name;
  final int? libraryId;
  final String? libraryName;
  final bool hasCover;
  final SeriesFollow follow;

  factory FollowedSeries.fromJson(Map json) {
    final series = json['series'] as Map;
    final library = series['library'];
    return FollowedSeries(
      seriesId: toInt(series['id']) ?? 0,
      name: series['name']?.toString() ?? '',
      libraryId: library is Map ? toInt(library['id']) : null,
      libraryName: library is Map ? library['name']?.toString() : null,
      hasCover: series['cover'] == true,
      follow: SeriesFollow.fromJson(json['follow']) ?? const SeriesFollow(),
    );
  }
}
