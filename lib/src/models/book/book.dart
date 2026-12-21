import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../json.dart';
import '../../kuebiko_http_client.dart';
import 'conversion.dart';
import 'download.dart';
import 'progress.dart';
import '../task/job_type.dart';
import '../task/job_status.dart';
import '../task/task.dart';
import 'upload.dart';
import 'book_sorting.dart';
import 'sorting_direction.dart';
import 'formats.dart';
import 'book_type.dart';
import 'auto_merge.dart';
import '../../interfaces/book.dart';
import '../../interfaces/cache_controller.dart';
import '../../interfaces/library.dart';
import '../../exception/job_failed_exception.dart';
import 'book_hints.dart';
import 'book_suggestion.dart';
import 'book_meta.dart';

class KuebikoBook implements Book {
  final int id;
  String name;
  @override
  String? path;
  Library _library;
  final CacheController _cacheController;

  final KuebikoHttpClient _httpClient;

  KuebikoBook(this.id, this._library, this.name, this._cacheController, this._httpClient, {this.path, this.listedSeriesId});

  /// The series as the list of the server names it (#71); null without one or from an older server.
  final int? listedSeriesId;

  Library get library => _library;

  /// Builds a book from a list entry (`{id, name, path?, library, series?}`).
  static Future<Book> fromListItem(Map item, CacheController cacheController, KuebikoHttpClient httpClient, {Library? library}) async {
    Library bookLibrary = library ?? await cacheController.libraryCache.getById(toInt(item['library'])!.toString());
    return KuebikoBook(
        toInt(item['id'])!,
        bookLibrary,
        item['name'].toString(),
        cacheController,
        httpClient,
        path: item['path'],
        listedSeriesId: toInt(item['series'])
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
      BookMeta? meta,
      CacheController cacheController,
      KuebikoHttpClient httpClient,
      String filename,
      Stream<List<int>> fileStream,
      int fileLength,
      {BookHints? hints, AutoMerge autoMerge = AutoMerge.ignore}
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
      ...?meta?.toHints().toMap().map((key, value) => MapEntry(key, value.toString())),
      ...?hints?.toMap().map((key, value) => MapEntry(key, value.toString())),
    });

    Future<Task> task = httpClient.uploadWithProgress(
      httpClient.config.generateApiUri('/upload').toString(),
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
    // errors are delivered to the users of task and book
    task.ignore();

    return KuebikoUpload.fromTask(
        progressController.stream,
        task,
        () async => _waitForBook(await task, library, cacheController, httpClient)
    );
  }

  /// Polls the import job until it is finished and returns the created book.
  static Future<Book> _waitForBook(Task task, Library library, CacheController cacheController, KuebikoHttpClient httpClient) async {
    Uri uri = httpClient.config.generateApiUri('/tasks/' + task.id);
    while (true) {
      task = Task.fromJson(jsonBody(await httpClient.get(uri))['task']);
      if (task.status == JobStatus.failed || task.status == JobStatus.expired) {
        throw JobFailedException(task);
      }
      if (task.status == JobStatus.completed) {
        if (task.book == null) {
          throw JobFailedException(task);
        }
        Library bookLibrary = task.library == null || task.library == library.id
            ? library
            : await cacheController.libraryCache.getById(task.library.toString());
        KuebikoBook book = KuebikoBook(task.book!, bookLibrary, task.filename ?? '', cacheController, httpClient);
        Map metadata = jsonBody(await httpClient.get(
            httpClient.config.generateApiUri('/metadata', queryParameters: book._ids)
        ))['book'] ?? {};
        book.name = metadata['name']?.toString() ?? book.name;
        book.path = metadata['path']?.toString();
        return book;
      }
      await Future.delayed(uploadPollInterval);
    }
  }

  /// How often [KuebikoUpload.book] asks the server whether the import is finished.
  static Duration uploadPollInterval = Duration(seconds: 1);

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

  Future<String> convert(Formats format) async {
    Conversion conversion = await startConversion(format);
    return conversion.convertId ?? '';
  }

  Future<String> convertStatus(String convertId) async {
    Conversion conversion = await conversionStatus(convertId);
    return conversion.status?.value ?? '';
  }

  Future<Conversion> startConversion(Formats format) async {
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

  Future<Conversion> conversionStatus(String convertId) async {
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
  Future<List<BookSuggestion>> suggestions() async {
    Response res = await _httpClient.get(_httpClient.config.generateApiUri('/suggestions', queryParameters: _ids));
    List raw = jsonBody(res)['suggestions'] ?? [];
    return raw.map((entry) => BookSuggestion.fromJson(entry as Map)).toList();
  }

  Future<Map> metadata() async {
    Uri uri = _httpClient.config.generateApiUri('/metadata', queryParameters: _ids);
    Response res = await _httpClient.get(uri);
    Map metadata = Map.of(jsonBody(res)['book'] ?? {});
    int? seriesId = metadata['series'] is Map ? toInt(metadata['series']['id']) : null;
    metadata['series'] = seriesId == null ? null : await _cacheController.seriesCache.getById(seriesId.toString());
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
    /// Empty takes it away; usually it comes from the metadata (#63).
    String? isbn,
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
          'isbn': isbn,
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
    return Progress(currentPage: toInt(json['reading_page']) ?? 0, maxPage: toInt(json['max_page']) ?? 0);
  }
}
