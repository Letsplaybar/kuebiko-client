import '../../json.dart';
import '../release/release_volume.dart';
import 'notifications.dart';

/// Something the user is told (#19), from [Notifications.list]. For now new volumes of followed series on the
/// server; a volume of many that arrived together is one entry with [count].
class KuebikoNotification {
  const KuebikoNotification({
    required this.id,
    required this.kind,
    this.seriesId,
    this.seriesName,
    this.libraryId,
    this.ebookId,
    this.title,
    this.count = 1,
    this.read = false,
    this.createdAt,
    this.release,
  });

  /// For [isRelease] and [isAnnouncement] the volume in shops (#32).
  final ReleaseVolume? release;

  final int id;

  /// `new_volumes`; other kinds may follow, so show unknown ones in a neutral way.
  final String kind;
  final int? seriesId;
  final String? seriesName;
  final int? libraryId;

  /// The newest volume of the entry.
  final int? ebookId;
  final String? title;

  /// How many volumes arrived together.
  final int count;
  final bool read;

  /// When the entry was written or last extended (UTC).
  final DateTime? createdAt;

  bool get isNewVolumes => kind == 'new_volumes';

  /// A volume is out in shops (#32).
  bool get isRelease => kind == 'release';

  /// A volume is announced (#32).
  bool get isAnnouncement => kind == 'announcement';

  factory KuebikoNotification.fromJson(Map json) {
    final series = json['series'];
    return KuebikoNotification(
      id: toInt(json['id']) ?? 0,
      kind: json['kind']?.toString() ?? '',
      seriesId: series is Map ? toInt(series['id']) : null,
      seriesName: series is Map ? series['name']?.toString() : null,
      libraryId: toInt(json['library_id']),
      ebookId: toInt(json['ebook_id']),
      title: json['title']?.toString(),
      count: toInt(json['count']) ?? 1,
      read: json['read'] == true,
      createdAt: DateTime.tryParse('${json['created_at'] ?? ''}'.replaceFirst(' ', 'T') + 'Z'),
      release: ReleaseVolume.fromJson(json['release']),
    );
  }

  KuebikoNotification asRead() => KuebikoNotification(
    id: id,
    kind: kind,
    seriesId: seriesId,
    seriesName: seriesName,
    libraryId: libraryId,
    ebookId: ebookId,
    title: title,
    count: count,
    read: true,
    createdAt: createdAt,
    release: release,
  );
}
