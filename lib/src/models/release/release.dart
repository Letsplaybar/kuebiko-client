import '../../json.dart';
import 'release_volume.dart';

/// A new or announced volume of a series in its language (#32).
class Release {
  const Release({
    required this.id,
    required this.seriesId,
    required this.seriesName,
    this.libraryId,
    this.title,
    required this.volume,
    this.onServer = false,
  });

  final int id;
  final int seriesId;
  final String seriesName;
  final int? libraryId;
  final String? title;
  final ReleaseVolume volume;

  /// The volume is on this server already.
  final bool onServer;

  factory Release.fromJson(Map json) {
    final series = json['series'] as Map? ?? const {};
    return Release(
      id: toInt(json['id']) ?? 0,
      seriesId: toInt(series['id']) ?? 0,
      seriesName: series['name']?.toString() ?? '',
      libraryId: toInt(series['library_id']),
      title: json['title']?.toString(),
      volume: ReleaseVolume.fromJson(json)!,
      onServer: json['on_server'] == true,
    );
  }
}
