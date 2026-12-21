import 'dart:typed_data';

import '../../json.dart';
import '../../kuebiko_http_client.dart';

/// A title AniList or MangaBaka recommends that is not on this server.
class AniListTitle {
  AniListTitle({
    this.anilistId,
    this.mangabakaId,
    required this.title,
    this.format,
    this.rating,
    required this.url,
    this.source = 'anilist',
    String? image,
    KuebikoHttpClient? httpClient,
  }) : _image = image,
       _httpClient = httpClient;

  final int? anilistId;
  final int? mangabakaId;
  final String title;
  final String? format;

  /// AniList: votes for the recommendation; MangaBaka: rating of the series, 0 to 100.
  final int? rating;
  final String url;

  /// `anilist` or `mangabaka`: who recommends it and where [url] leads.
  final String source;
  final String? _image;
  final KuebikoHttpClient? _httpClient;

  bool get hasImage => _image != null;

  factory AniListTitle.fromJson(Map json, KuebikoHttpClient httpClient) => AniListTitle(
    anilistId: toInt(json['anilist_id']),
    mangabakaId: toInt(json['mangabaka_id']),
    title: json['title']?.toString() ?? '',
    format: json['format']?.toString(),
    rating: toInt(json['rating']),
    url: json['url']?.toString() ?? '',
    source: json['source']?.toString() ?? 'anilist',
    image: json['image']?.toString(),
    httpClient: httpClient,
  );

  Future<Uint8List?> image({int? maxWidth}) async {
    final image = _image, client = _httpClient;
    if (image == null || client == null) return null;
    Uri uri = client.config.generateApiUri(image.replaceFirst(RegExp(r'^/v1'), ''), queryParameters: {'max-width': maxWidth});
    return client.getBytes(uri, headers: {'Accept': 'image/*'});
  }
}
