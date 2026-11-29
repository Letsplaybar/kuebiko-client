import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../json.dart';
import '../kuebiko_http_client.dart';
import '../models/conversion.dart';
import '../models/download.dart';
import '../models/progress.dart';
import '../models/task.dart';
import '../models/upload.dart';
import '../interfaces/book.dart';
import '../interfaces/cache_controller.dart';
import '../interfaces/library.dart';
import 'book_meta.dart';

class KuebikoBook implements Book {
  final int id;
  String name;
  String? path;
  Library _library;
  final CacheController _cacheController;

  final KuebikoHttpClient _httpClient;

  KuebikoBook(this.id, this._library, this.name, this._cacheController, this._httpClient, {this.path});

  Library get library => _library;

  /// Builds a book from a list entry (`{id, name, path?, library}`).
  static Future<Book> fromListItem(Map item, CacheController cacheController, KuebikoHttpClient httpClient, {Library? library}) async {
    Library bookLibrary = library ?? await cacheController.libraryCache.getById(toInt(item['library'])!);
    return KuebikoBook(
        toInt(item['id'])!,
        bookLibrary,
        item['name'].toString(),
        cacheController,
        httpClient,
        path: item['path']
    );
  }

  static Future<List<Book>> fromList(dynamic items, CacheController cacheController, KuebikoHttpClient httpClient, {Library? library}) async {
    List<Book> books = [];
    for (Map item in (items as List?) ?? []) {
      books.add(await fromListItem(item, cacheController, httpClient, library: library));
    }
    return books;
  }

  /// Uploads a book; the server stores it and creates an import job for the worker.
  static KuebikoUpload upload(
      Library library,
      CacheController cacheController,
      KuebikoHttpClient httpClient,
      String filename,
      Stream<List<int>> fileStream,
      int fileLength,
      {BookMeta? meta, AutoMerge autoMerge = AutoMerge.ignore}
  ) {
    final progressController = StreamController<double>();

    final formData = FormData.fromMap({
      'book': MultipartFile.fromStream(
        () => fileStream,
        fileLength,
        filename: filename,
      ),
      'library': library.id.toString(),
      'autoMerge': autoMerge.name,
      ...?meta?.toMap().map((key, value) => MapEntry(key, value.toString())),
    });

    Future<Task> task = httpClient.uploadWithProgress(
      httpClient.config.generateApiUri('/upload'),
      formData,
      onSendProgress: (sent, total) {
        if (total > 0) {
          progressController.add((sent / total) * 100);
        }
      },
    ).then((Response response) {
      progressController.close();
      Map json = jsonBody(response);
      return Task(
          id: json['jobId'].toString(),
          type: JobType.import,
          status: JobStatus.waiting,
          library: library.id,
          filename: json['bookname']
      );
    }).catchError((error) {
      progressController.close();
      throw error;
    });

    return KuebikoUpload(progressController.stream, task);
  }

  static Future<List<Book>> getBooks(BookSorting sort, SortingDirection direction, CacheController cacheController, KuebikoHttpClient httpClient) async {
    Uri uri = httpClient.config.generateApiUri(
        '/books',
        queryParameters: {
          'sort': sort.name,
          'direction': direction.name
        }
    );
    Response res = await httpClient.get(uri);
    return fromList(jsonBody(res)['books'], cacheController, httpClient);
  }

  Map<String, dynamic> get _ids => {
    'library': _library.id,
    'book': id
  };

  Future<KuebikoDownload> download([Formats? format]) async {
    Uri uri = this._httpClient.config.generateApiUri(
        '/download',
        queryParameters: {
          ..._ids,
          'format': format?.name
        }
    );
    return await this._httpClient.getFile(uri);
  }

  Future<Conversion> convert(Formats format) async {
    Uri uri = this._httpClient.config.generateApiUri(
        '/convert',
        queryParameters: {
          ..._ids,
          'format': format.name
        }
    );
    Response res = await _httpClient.put(uri);
    return Conversion.fromJson(jsonBody(res));
  }

  Future<Conversion> convertStatus(String convertId) async {
    Uri uri = _httpClient.config.generateApiUri(
        '/convert/status',
        queryParameters: {
          'convertId': convertId
        }
    );
    Response res = await _httpClient.get(uri);
    return Conversion.fromJson(jsonBody(res));
  }

  Future<void> delete() async {
    Uri uri = _httpClient.config.generateApiUri('/delete', queryParameters: _ids);
    await _httpClient.delete(uri);
  }

  /// The metadata of the book; `series` is resolved to a Series object (or null).
  Future<Map> metadata() async {
    Uri uri = _httpClient.config.generateApiUri('/metadata', queryParameters: _ids);
    Response res = await _httpClient.get(uri);
    Map metadata = Map.of(jsonBody(res)['book'] ?? {});
    int? seriesId = metadata['series'] is Map ? toInt(metadata['series']['id']) : null;
    metadata['series'] = seriesId == null ? null : await _cacheController.seriesCache.getById(seriesId);
    metadata['type'] = BookType.fromValue(metadata['type']) ?? metadata['type'];
    metadata['locked'] = stringList(metadata['locked']) ?? <String>[];
    return metadata;
  }

  Future<void> update({
    String? name,
    String? author,
    int? series,
    num? numberOfVolume,
    String? publisher,
    String? language,
    List<String>? genre,
    List<String>? tag,
    String? description,
    String? ageRating,
    DateTime? releaseDate,
    BookType? type,
    List<String>? locked
  }) async {
    Uri uri = _httpClient.config.generateApiUri('/update');
    Response res = await _httpClient.put(
        uri,
        data: withoutNulls({
          ..._ids,
          'name': name,
          'author': author,
          'series': series,
          'number_of_volume': numberOfVolume,
          'publisher': publisher,
          'language': language,
          'genre': genre,
          'tag': tag,
          'description': description,
          'age_rating': ageRating,
          'release_date': releaseDate == null ? null : _formatDate(releaseDate),
          'type': type?.value,
          'locked': locked
        })
    );
    if (name != null) {
      this.name = name;
    }
    this.path = jsonBody(res)['path'] ?? this.path;
  }

  static String _formatDate(DateTime date) =>
      date.year.toString().padLeft(4, '0') + '-' +
      date.month.toString().padLeft(2, '0') + '-' +
      date.day.toString().padLeft(2, '0');

  Future<Task> renewMetadata() async {
    Uri uri = _httpClient.config.generateApiUri('/book/metadata', queryParameters: _ids);
    Response res = await _httpClient.put(uri);
    return Task.fromJobResponse(jsonBody(res), JobType.metadataRefresh);
  }

  Future<Uint8List> cover({int? maxWidth, int? maxHeight}) async {
    Uri uri = this._httpClient.config.generateApiUri(
        '/cover',
        queryParameters: {
          ..._ids,
          'max-width': maxWidth,
          'max-hight': maxHeight
        }
    );
    return _httpClient.getBytes(uri, headers: {'Accept': 'image/*'});
  }

  String get _progressPath => '/' + _library.id.toString() + '/' + this.id.toString() + '/progress';

  Future<void> setProgress(Progress progress) async {
    Uri uri = this._httpClient.config.generateApiUri(
        _progressPath,
        queryParameters: {
          'reading_page': progress.currentPage
        }
    );
    await _httpClient.put(uri);
  }

  Future<Progress> getProgress() async {
    Uri uri = this._httpClient.config.generateApiUri(_progressPath);
    Response res = await _httpClient.get(uri);
    Map json = jsonBody(res);
    return Progress(currentPage: toInt(json['reading_page']) ?? 0, maxPage: toInt(json['max_page']));
  }
}
