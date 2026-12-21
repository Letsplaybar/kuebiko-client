import 'package:dio/dio.dart';

import '../json.dart';
import '../kuebiko_http_client.dart';

/// What a user wants to hear about a series they follow (#31).
class SeriesFollow {
  const SeriesFollow({this.newVolumes = true, this.releases = true});

  /// New volumes on this server.
  final bool newVolumes;

  /// New releases in shops.
  final bool releases;

  static SeriesFollow? fromJson(Object? json) => json is Map
      ? SeriesFollow(newVolumes: json['new_volumes'] != false, releases: json['releases'] != false)
      : null;

  Map<String, bool> toJson() => {'new_volumes': newVolumes, 'releases': releases};

  @override
  bool operator ==(Object other) =>
      other is SeriesFollow && other.newVolumes == newVolumes && other.releases == releases;

  @override
  int get hashCode => Object.hash(newVolumes, releases);
}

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

/// Following series (#31) and the preference to follow a series on reading.
class Follows {
  Follows(this._httpClient);

  final KuebikoHttpClient _httpClient;

  /// The series the user follows, the latest first.
  Future<List<FollowedSeries>> list() async {
    Response res = await _httpClient.get(_httpClient.config.generateApiUri('/follows'));
    List raw = jsonBody(res)['follows'] ?? [];
    return raw.map((entry) => FollowedSeries.fromJson(entry as Map)).toList();
  }

  /// Whether starting to read a volume follows its series.
  Future<bool> followOnRead() async {
    Response res = await _httpClient.get(_httpClient.config.generateApiUri('/user/preferences'));
    return (jsonBody(res)['preferences'] as Map?)?['follow_on_read'] != false;
  }

  Future<void> setFollowOnRead(bool on) async {
    await _httpClient.put(_httpClient.config.generateApiUri('/user/preferences'), data: {'follow_on_read': on});
  }
}
