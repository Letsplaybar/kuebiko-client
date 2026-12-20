import 'dart:typed_data';

import '../json.dart';
import '../kuebiko_http_client.dart';

/// An author of a library (#54) with the series and the books without a series they wrote.
class LibraryAuthor {
  LibraryAuthor({
    required this.name,
    required this.key,
    required this.seriesIds,
    required this.bookIds,
    required this.bookCount,
    String? image,
    KuebikoHttpClient? httpClient,
  }) : _image = image,
       _httpClient = httpClient;

  /// `null` for books without an author.
  final String? name;

  /// Tells authors apart; spellings of one person share it. Empty for books without an author.
  final String key;
  final List<int> seriesIds;

  /// Books without a series.
  final List<int> bookIds;

  /// All books, also those in series.
  final int bookCount;

  final String? _image;
  final KuebikoHttpClient? _httpClient;

  /// A picture of a person of AniList with this name, from a series of the library.
  bool get hasImage => _image != null;

  factory LibraryAuthor.fromJson(Map json, [KuebikoHttpClient? httpClient]) => LibraryAuthor(
        name: json['name']?.toString(),
        key: json['key']?.toString() ?? '',
        seriesIds: ((json['series'] as List?) ?? const []).map(toInt).whereType<int>().toList(),
        bookIds: ((json['books'] as List?) ?? const []).map(toInt).whereType<int>().toList(),
        bookCount: toInt(json['book_count']) ?? 0,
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
