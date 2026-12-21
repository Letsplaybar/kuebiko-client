import 'dart:typed_data';

import '../../json.dart';
import '../../kuebiko_http_client.dart';

/// A writer, artist or character of a series.
class SeriesPerson {
  SeriesPerson({
    this.anilistId,
    required this.name,
    this.nativeName,
    required this.role,
    this.url,
    this.source = 'anilist',
    String? image,
    KuebikoHttpClient? httpClient,
  }) : _image = image,
       _httpClient = httpClient;

  /// Null for people MangaBaka names.
  final int? anilistId;
  final String name;
  final String? nativeName;

  /// Staff: "Story", "Art", "Story & Art"; characters: MAIN or SUPPORTING.
  final String role;

  /// The page at AniList or aniSearch, or of the series at MangaBaka.
  final String? url;

  /// `anilist`, `anisearch` or `mangabaka`.
  final String source;
  final String? _image;
  final KuebikoHttpClient? _httpClient;

  bool get hasImage => _image != null;

  factory SeriesPerson.fromJson(Map json, KuebikoHttpClient httpClient) => SeriesPerson(
    anilistId: toInt(json['anilist_id']),
    name: json['name']?.toString() ?? '',
    nativeName: json['native_name']?.toString(),
    role: json['role']?.toString() ?? '',
    url: json['url']?.toString(),
    source: json['source']?.toString() ?? 'anilist',
    image: json['image']?.toString(),
    httpClient: httpClient,
  );

  /// The picture, or null without one.
  Future<Uint8List?> image({int? maxWidth}) async {
    final image = _image, client = _httpClient;
    if (image == null || client == null) return null;
    final path = image.replaceFirst(RegExp(r'^/v1'), '');
    Uri uri = client.config.generateApiUri(path, queryParameters: {'max-width': maxWidth});
    return client.getBytes(uri, headers: {'Accept': 'image/*'});
  }
}
