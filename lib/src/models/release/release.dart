import '../../json.dart';
import 'missing_volume.dart';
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
    this.bookId,
    this.shop,
  });

  final int id;
  final int seriesId;
  final String seriesName;
  final int? libraryId;
  final String? title;
  final ReleaseVolume volume;

  /// The volume is on this server already.
  final bool onServer;

  /// The book of the volume on this server, for its cover (#79).
  final int? bookId;

  /// Cover, price and shops as for a volume not on the server (#77); null from a server before 0.2.4.
  final MissingVolume? shop;

  /// The volume as a card of the volumes not on the server shows it.
  MissingVolume get card => shop ?? MissingVolume(volume: volume, title: title);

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
      bookId: toInt(json['book_id']),
      shop: json.containsKey('links') ? MissingVolume.fromJson(json) : null,
    );
  }
}
