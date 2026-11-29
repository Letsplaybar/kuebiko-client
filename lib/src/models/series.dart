import 'package:dio/dio.dart';

import '../interfaces/book.dart';
import '../interfaces/cache_controller.dart';
import '../interfaces/series.dart';
import '../json.dart';
import '../kuebiko_http_client.dart';
import 'book.dart';

class KuebikoSeries implements Series {
  /// Lock field names of the API ("locked").
  static const String _fieldName = 'name';
  static const String _fieldAuthor = 'author';
  static const String _fieldDescription = 'description';
  static const String _fieldNumberOfVolumes = 'number_of_volume';
  static const String _fieldPublisher = 'publisher';
  static const String _fieldLanguage = 'language';
  static const String _fieldGenre = 'genre';
  static const String _fieldAgeRating = 'age_rating';
  static const String _fieldType = 'type';

  final int _id;
  String _name;
  String? _author;
  String? _description;
  int? _numberOfVolumes;
  String? _publisher;
  String? _language;
  List<String>? _genre;
  String? _ageRating;
  BookType? _type;
  List<String> _locked;
  final KuebikoHttpClient _httpClient;
  final CacheController _cacheController;

  KuebikoSeries(
      this._id,
      this._name,
      this._author,
      this._description,
      this._numberOfVolumes,
      this._publisher,
      this._language,
      this._genre,
      this._ageRating,
      this._type,
      this._locked,
      this._cacheController,
      this._httpClient
  );

  factory KuebikoSeries.fromJson(Map json, CacheController cacheController, KuebikoHttpClient httpClient) => KuebikoSeries(
      toInt(json['id'])!,
      json['name']?.toString() ?? '',
      json['author'],
      json['description'],
      toInt(json['number_of_volumes']),
      json['publisher'],
      json['language'],
      stringList(json['genre']),
      json['age_rating']?.toString(),
      BookType.fromValue(json['type']),
      // older servers used "number_of_volumes" as lock name
      (stringList(json['locked']) ?? []).map((field) => field == 'number_of_volumes' ? _fieldNumberOfVolumes : field).toList(),
      cacheController,
      httpClient
  );

  static Future<List<Series>> getAll(CacheController cacheController, KuebikoHttpClient httpClient) async {
    Uri uri = httpClient.config.generateApiUri('/series');
    Response res = await httpClient.get(uri);
    List seriesRaw = jsonBody(res)['series'] ?? [];
    return seriesRaw.map<Series>((seriesSingle) => KuebikoSeries.fromJson(seriesSingle, cacheController, httpClient)).toList();
  }

  static Future<Series> create({
    required String name,
    String? author,
    String? description,
    int? numberOfVolumes,
    String? publisher,
    String? language,
    List<String>? genre,
    String? ageRating,
    BookType? type,
    List<String> locked = const [],
    required CacheController cacheController,
    required KuebikoHttpClient httpClient
  }) async {
    Uri uri = httpClient.config.generateApiUri('/series/create');
    Response res = await httpClient.post(
        uri,
        data: withoutNulls({
          'name': name,
          'author': author,
          'description': description,
          'number_of_volumes': numberOfVolumes,
          'publisher': publisher,
          'language': language,
          'genre': genre,
          'age_rating': ageRating,
          'type': type?.value,
          'locked': locked
        })
    );
    Series series = KuebikoSeries(
        toInt(jsonBody(res)['series'])!,
        name,
        author,
        description,
        numberOfVolumes,
        publisher,
        language,
        genre,
        ageRating,
        type,
        List.of(locked),
        cacheController,
        httpClient
    );
    await cacheController.seriesCache.update();
    return series;
  }

  Future<void> update() async {
    Uri uri = _httpClient.config.generateApiUri('/series/update');
    await _httpClient.put(
        uri,
        data: withoutNulls({
          'series': id,
          'name': _name,
          'author': _author,
          'description': _description,
          'number_of_volumes': _numberOfVolumes,
          'publisher': _publisher,
          'language': _language,
          'genre': _genre,
          'age_rating': _ageRating,
          'type': _type?.value,
          'locked': _locked
        })
    );
  }

  Future<void> delete() async {
    Uri uri = _httpClient.config.generateApiUri(
        '/series/delete',
        queryParameters: {
          'series': id
        }
    );
    await _httpClient.delete(uri);
    await _cacheController.seriesCache.update();
  }

  Future<List<Book>> books(BookSorting sorting, SortingDirection direction) async {
    Uri uri = _httpClient.config.generateApiUri(
        '/series/' + id.toString() + '/books',
        queryParameters: {
          'sort': sorting.name,
          'direction': direction.name
        }
    );
    Response res = await _httpClient.get(uri);
    return KuebikoBook.fromList(jsonBody(res)['books'], _cacheController, _httpClient);
  }

  Series _unlock(String field) {
    this._locked.remove(field);
    return this;
  }

  Series _lock(String field) {
    if (!this._locked.contains(field)) {
      this._locked.add(field);
    }
    return this;
  }

  Series unlockName() => _unlock(_fieldName);

  Series unlockAuthor() => _unlock(_fieldAuthor);

  Series unlockDescription() => _unlock(_fieldDescription);

  Series unlockNumberOfVolumes() => _unlock(_fieldNumberOfVolumes);

  Series unlockPublisher() => _unlock(_fieldPublisher);

  Series unlockLanguage() => _unlock(_fieldLanguage);

  Series unlockGenre() => _unlock(_fieldGenre);

  Series unlockAgeRating() => _unlock(_fieldAgeRating);

  Series unlockType() => _unlock(_fieldType);

  Series lockName() => _lock(_fieldName);

  Series lockAuthor() => _lock(_fieldAuthor);

  Series lockDescription() => _lock(_fieldDescription);

  Series lockNumberOfVolumes() => _lock(_fieldNumberOfVolumes);

  Series lockPublisher() => _lock(_fieldPublisher);

  Series lockLanguage() => _lock(_fieldLanguage);

  Series lockGenre() => _lock(_fieldGenre);

  Series lockAgeRating() => _lock(_fieldAgeRating);

  Series lockType() => _lock(_fieldType);

  @override
  int get id => _id;

  @override
  String get name => _name;

  @override
  String? get author => _author;

  @override
  String? get description => _description;

  @override
  int? get numberOfVolumes => _numberOfVolumes;

  @override
  String? get publisher => _publisher;

  @override
  String? get language => _language;

  @override
  List<String>? get genre => _genre;

  @override
  String? get ageRating => _ageRating;

  @override
  BookType? get type => _type;

  @override
  List<String> get locked => List.unmodifiable(_locked);

  @override
  set name(String name) {
    this._name = name;
    this.lockName();
  }

  @override
  set author(String? author) {
    this._author = author;
    this.lockAuthor();
  }

  @override
  set description(String? description) {
    this._description = description;
    this.lockDescription();
  }

  @override
  set numberOfVolumes(int? numberOfVolumes) {
    this._numberOfVolumes = numberOfVolumes;
    this.lockNumberOfVolumes();
  }

  @override
  set publisher(String? publisher) {
    this._publisher = publisher;
    this.lockPublisher();
  }

  @override
  set language(String? language) {
    this._language = language;
    this.lockLanguage();
  }

  @override
  set genre(List<String>? genre) {
    this._genre = genre;
    this.lockGenre();
  }

  @override
  set ageRating(String? ageRating) {
    this._ageRating = ageRating;
    this.lockAgeRating();
  }

  @override
  set type(BookType? type) {
    this._type = type;
    this.lockType();
  }
}
