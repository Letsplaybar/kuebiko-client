import '../../json.dart';

class AniListInfo {
  AniListInfo({required this.id, required this.url, this.status, this.averageScore});

  final int id;
  final String url;

  /// RELEASING, FINISHED, HIATUS, CANCELLED, NOT_YET_RELEASED
  final String? status;

  /// 0 to 100.
  final int? averageScore;

  factory AniListInfo.fromJson(Map json) => AniListInfo(
    id: toInt(json['id']) ?? 0,
    url: json['url']?.toString() ?? '',
    status: json['status']?.toString(),
    averageScore: toInt(json['average_score']),
  );
}
