import 'package:dio/dio.dart';

import '../../json.dart';
import '../../kuebiko_http_client.dart';
import 'followed_series.dart';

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
