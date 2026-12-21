import '../../json.dart';

/// The entry of a series at aniSearch (#34).
class AniSearchInfo {
  AniSearchInfo({required this.id, this.url, this.status, this.score, this.rank, this.synopsis, this.synopsisSource, this.synopsisLanguage});

  final int id;

  /// The entry at aniSearch. A [synopsis] with [synopsisSource] `anisearch` may only be shown with this link.
  final String? url;

  /// In German, as aniSearch writes it.
  final String? status;

  /// 0 to 100.
  final int? score;
  final int? rank;

  /// German if there is one, else English.
  final String? synopsis;

  /// `anisearch` or `blurb` (the publisher's text).
  final String? synopsisSource;
  final String? synopsisLanguage;

  factory AniSearchInfo.fromJson(Map json) {
    final synopsis = json['synopsis'];
    return AniSearchInfo(
      id: toInt(json['id']) ?? 0,
      url: json['url']?.toString(),
      status: json['status']?.toString(),
      score: toInt(json['score']),
      rank: toInt(json['rank']),
      synopsis: synopsis is Map ? synopsis['text']?.toString() : null,
      synopsisSource: synopsis is Map ? synopsis['source']?.toString() : null,
      synopsisLanguage: synopsis is Map ? synopsis['language']?.toString() : null,
    );
  }
}
