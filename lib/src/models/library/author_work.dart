import 'dart:typed_data';

import '../../json.dart';
import '../../kuebiko_http_client.dart';

/// Another work of an author that is not on the server (#67), as AniList knows it.
class AuthorWork {
  AuthorWork({
    required this.anilistId,
    required this.title,
    required this.url,
    this.format,
    this.role,
    String? image,
    KuebikoHttpClient? httpClient,
  }) : _image = image,
       _httpClient = httpClient;

  final int anilistId;
  final String title;

  /// MANGA, NOVEL or ONE_SHOT.
  final String? format;

  /// What the author did, as AniList names it.
  final String? role;

  /// The page at AniList.
  final String url;
  final String? _image;
  final KuebikoHttpClient? _httpClient;

  bool get hasImage => _image != null;

  factory AuthorWork.fromJson(Map json, [KuebikoHttpClient? httpClient]) => AuthorWork(
        anilistId: toInt(json['anilist_id']) ?? 0,
        title: json['title']?.toString() ?? '',
        url: json['url']?.toString() ?? '',
        format: json['format']?.toString(),
        role: json['role']?.toString(),
        image: json['image']?.toString(),
        httpClient: httpClient,
      );

  /// The cover, or null without one.
  Future<Uint8List?> image({int? maxWidth}) async {
    final image = _image, client = _httpClient;
    if (image == null || client == null) return null;
    final path = image.replaceFirst(RegExp(r'^/v1'), '');
    Uri uri = client.config.generateApiUri(path, queryParameters: {'max-width': maxWidth});
    return client.getBytes(uri, headers: {'Accept': 'image/*'});
  }
}
