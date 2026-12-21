import '../../json.dart';

/// The entry of a series at MangaBaka (#50).
class MangaBakaInfo {
  MangaBakaInfo({required this.id, this.url, this.status, this.rating});

  final int id;
  final String? url;

  /// releasing, completed, hiatus, cancelled, upcoming, unknown
  final String? status;

  /// 0 to 100.
  final int? rating;

  factory MangaBakaInfo.fromJson(Map json) => MangaBakaInfo(
    id: toInt(json['id']) ?? 0,
    url: json['url']?.toString(),
    status: json['status']?.toString(),
    rating: toInt(json['rating']),
  );
}
