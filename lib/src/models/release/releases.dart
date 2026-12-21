import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../json.dart';
import '../../kuebiko_http_client.dart';
import 'release.dart';
import 'missing_volume.dart';

/// Releases in shops (#32); only Kuebiko servers offer them.
class Releases {
  Releases(this._httpClient);

  final KuebikoHttpClient _httpClient;

  /// New and announced volumes of the series the user follows for releases: announced first, then the latest.
  Future<List<Release>> list() => _get('/releases');

  /// New and announced volumes of one series, the highest number first.
  Future<List<Release>> ofSeries(int seriesId) => _get('/series/$seriesId/releases');

  /// The volumes of a series that are not on the server, by number (#69).
  Future<List<MissingVolume>> missing(int seriesId) async {
    Response res = await _httpClient.get(_httpClient.config.generateApiUri('/series/$seriesId/missing'));
    List raw = jsonBody(res)['missing'] ?? [];
    return raw.map((entry) => MissingVolume.fromJson(entry as Map)).toList();
  }

  /// The cover Kuebiko keeps for a volume that is not on the server (#69), see [MissingVolume.coverRelease].
  Future<Uint8List?> cover(int releaseId, {int? maxWidth}) => _httpClient.getBytes(
    _httpClient.config.generateApiUri('/releases/$releaseId/cover', queryParameters: {'max-width': maxWidth}),
    headers: {'Accept': 'image/*'},
  );

  Future<List<Release>> _get(String path) async {
    Response res = await _httpClient.get(_httpClient.config.generateApiUri(path));
    List raw = jsonBody(res)['releases'] ?? [];
    return raw.map((entry) => Release.fromJson(entry as Map)).toList();
  }
}
