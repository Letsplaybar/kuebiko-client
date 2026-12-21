import 'package:dio/dio.dart';

import '../book/book_sorting.dart';
import '../book/sorting_direction.dart';
import '../book/auto_merge.dart';
import '../../interfaces/book.dart';
import '../../interfaces/cache_controller.dart';
import '../../interfaces/library.dart';
import '../../interfaces/series.dart';
import '../../json.dart';
import '../../kuebiko_http_client.dart';
import '../book/book.dart';
import '../book/book_hints.dart';
import '../book/book_meta.dart';
import 'library_author.dart';
import 'author_work.dart';
import 'library_terms.dart';
import '../series/series.dart';
import '../task/job_type.dart';
import '../task/task.dart';
import '../book/upload.dart';

class KuebikoLibrary implements Library {
  final int id;
  String name;
  String path;
  @override
  final bool canUpload;
  @override
  bool fetchDetails;
  @override
  bool adultContent;
  final CacheController _cacheController;
  final KuebikoHttpClient _httpClient;

  KuebikoLibrary(this.id, this.name, this.path, this._cacheController, this._httpClient,
      {this.canUpload = true, this.fetchDetails = false, this.adultContent = false});

  static Future<List<Library>> getAll(CacheController cacheController, KuebikoHttpClient httpClient) async {
    Uri uri = httpClient.config.generateApiUri('/library');
    Response res = await httpClient.get(uri);
    List rawLibrary = jsonBody(res)['library'] ?? [];
    return rawLibrary.map<Library>((library) => KuebikoLibrary(
        toInt(library['id'])!,
        library['name'].toString(),
        library['path'].toString(),
        cacheController,
        httpClient,
        // older servers do not say: there everybody could upload
        canUpload: library['upload'] != false,
        fetchDetails: library['fetch_details'] == true,
        adultContent: library['adult_content'] == true
    )).toList();
  }

  static Future<Library> create(String name, String path, CacheController cacheController, KuebikoHttpClient httpClient,
      {bool fetchDetails = false, bool adultContent = false}) async {
    Uri uri = httpClient.config.generateApiUri('/library/create');
    Response res = await httpClient.post(
        uri,
        data: {
          'path': path,
          'name': name,
          'fetch_details': fetchDetails,
          'adult_content': adultContent
        }
    );
    Library library = KuebikoLibrary(toInt(jsonBody(res)['library'])!, name, path, cacheController, httpClient,
        fetchDetails: fetchDetails, adultContent: adultContent);
    await cacheController.libraryCache.update();
    return library;
  }

  KuebikoUpload upload(String filename, BookMeta? meta, Stream<List<int>> fileContent, int fileLength, {BookHints? hints, AutoMerge autoMerge = AutoMerge.ignore})
  => KuebikoBook.upload(this, meta, _cacheController, _httpClient, filename, fileContent, fileLength, hints: hints, autoMerge: autoMerge);

  Future<Task> scan() async {
    Uri uri = _httpClient.config.generateApiUri(
        '/library/scan',
        queryParameters: {
          'library': id
        }
    );
    Response res = await _httpClient.put(uri);
    return Task.fromJobResponse(jsonBody(res), JobType.scan);
  }

  Future<void> update() async {
    Uri uri = _httpClient.config.generateApiUri('/library/update');
    await _httpClient.put(
        uri,
        data: {
          'library': id,
          'name': name,
          'path': path,
          'fetch_details': fetchDetails,
          'adult_content': adultContent
        }
    );
  }

  Future<Task> renewMetadata() async {
    Uri uri = _httpClient.config.generateApiUri(
        '/library/metadata',
        queryParameters: {
          'library': id
        }
    );
    Response res = await _httpClient.put(uri);
    return Task.fromJobResponse(jsonBody(res), JobType.metadataRefresh);
  }

  Future<void> delete() async {
    Uri uri = _httpClient.config.generateApiUri(
        '/library/delete',
        queryParameters: {
          'library': id
        }
    );
    await _httpClient.delete(uri);
    await _cacheController.libraryCache.update();
  }

  Future<List<LibraryAuthor>> authors() async {
    Response res = await _httpClient.get(_httpClient.config.generateApiUri('/library/$id/authors'));
    List raw = jsonBody(res)['authors'] ?? [];
    return raw.map((author) => LibraryAuthor.fromJson(author as Map, _httpClient)).toList();
  }

  Future<List<AuthorWork>> authorWorks(String key) async {
    Response res = await _httpClient.get(
        _httpClient.config.generateApiUri('/library/$id/authors/works', queryParameters: {'key': key}));
    List raw = jsonBody(res)['works'] ?? [];
    return raw.map((work) => AuthorWork.fromJson(work as Map, _httpClient)).toList();
  }

  Future<LibraryTerms> terms() async {
    Response res = await _httpClient.get(_httpClient.config.generateApiUri('/library/$id/genres'));
    return LibraryTerms.fromJson(jsonBody(res));
  }

  Future<List<Series>> series() async {
    Uri uri = _httpClient.config.generateApiUri('/' + this.id.toString() + '/series');
    Response res = await _httpClient.get(uri);
    List seriesRaw = jsonBody(res)['series'] ?? [];
    return seriesRaw.map<Series>((seriesSingle) => KuebikoSeries.fromJson(seriesSingle, _cacheController, _httpClient)).toList();
  }

  Future<List<Book>> books(BookSorting sorting, SortingDirection direction) async {
    Uri uri = _httpClient.config.generateApiUri(
        '/library/' + id.toString() + '/books',
        queryParameters: {
          'sort': sorting.name,
          'direction': direction.name
        }
    );
    Response res = await _httpClient.get(uri);
    return KuebikoBook.fromList(jsonBody(res)['books'], _cacheController, _httpClient, library: this);
  }

  /// Admin: sub folders of [path] (relative to the libraries root; empty for the root).
  static Future<List<String>> getFolderContent(String? path, KuebikoHttpClient httpClient) async {
    Uri uri = httpClient.config.generateApiUri(
        '/folder',
        queryParameters: {
          'path': path
        }
    );
    Response res = await httpClient.get(uri);
    return stringList(jsonBody(res)['child']) ?? [];
  }

  /// Admin: creates a folder (relative to the libraries root).
  static Future<void> createFolder(String path, KuebikoHttpClient httpClient) async {
    Uri uri = httpClient.config.generateApiUri(
        '/folder',
        queryParameters: {
          'path': path
        }
    );
    await httpClient.put(uri);
  }

  static Future<Task> scanAll(KuebikoHttpClient httpClient) async {
    Uri uri = httpClient.config.generateApiUri('/scan');
    Response res = await httpClient.put(uri);
    return Task.fromJobResponse(jsonBody(res), JobType.scan);
  }

  static Future<Task> renewMetadataAll(KuebikoHttpClient httpClient) async {
    Uri uri = httpClient.config.generateApiUri('/renewMetadata');
    Response res = await httpClient.put(uri);
    return Task.fromJobResponse(jsonBody(res), JobType.metadataRefresh);
  }
}
