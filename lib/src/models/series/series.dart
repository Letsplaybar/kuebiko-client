import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../book/book_sorting.dart';
import '../book/sorting_direction.dart';
import '../book/book_type.dart';
import '../../interfaces/book.dart';
import '../../interfaces/cache_controller.dart';
import '../../interfaces/series.dart';
import '../../json.dart';
import '../../kuebiko_http_client.dart';
import '../book/book.dart';
import '../follow/series_follow.dart';
import 'series_details.dart';
import 'series_suggestions.dart';
import 'series_reviews.dart';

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

  final String _id;
  String _name;
  String? _author;
  String? _description;
  int? _numberOfVolumes;
  String? _publisher;
  String? _language;
  List<String> _genre;
  String? _ageRating;
  String? _type;
  List<String> _locked;
  final KuebikoHttpClient _httpClient;
  final CacheController _cacheController;

  /// [genre] is a comma separated list.
  KuebikoSeries(
      this._id,
      this._name,
      this._author,
      String description,
      this._numberOfVolumes,
      String publisher,
      String language,
      String genre,
      int? ageRating,
      String type,
      this._locked,
      this._cacheController,
      this._httpClient
  ) : _description = description,
      _publisher = publisher,
      _language = language,
      _genre = stringList(genre) ?? [],
      _ageRating = ageRating?.toString(),
      _type = type;

  KuebikoSeries._raw(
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

  factory KuebikoSeries.fromJson(Map json, CacheController cacheController, KuebikoHttpClient httpClient) => KuebikoSeries._raw(
      json['id'].toString(),
      json['name']?.toString() ?? '',
      json['author'],
      json['description'],
      toInt(json['number_of_volumes']),
      json['publisher'],
      json['language'],
      stringList(json['genre']) ?? [],
      json['age_rating']?.toString(),
      json['type']?.toString(),
      // older servers used "number_of_volumes" as lock name
      (stringList(json['locked']) ?? []).map((field) => field == 'number_of_volumes' ? _fieldNumberOfVolumes : field).toList(),
      cacheController,
      httpClient
  )
    ..hasCover = json['cover'] == true
    ..follow = SeriesFollow.fromJson(json['follow']);

  int get _serverId => toInt(_id)!;

  @override
  bool hasCover = false;

  @override
  SeriesFollow? follow;

  @override
  Future<SeriesFollow> setFollow({bool? newVolumes, bool? releases}) async {
    Uri uri = _httpClient.config.generateApiUri('/series/$_serverId/follow');
    Response res = await _httpClient.put(uri, data: {
      if (newVolumes != null) 'new_volumes': newVolumes,
      if (releases != null) 'releases': releases,
    });
    return follow = SeriesFollow.fromJson(jsonBody(res)['follow']) ?? const SeriesFollow();
  }

  /// Admin (#74): the server loads the details of the series from AniList, MangaBaka and aniSearch again in the
  /// background and looks a missing id up again.
  Future<void> refreshMetadata() async {
    await _httpClient.put(_httpClient.config.generateApiUri('/series/metadata'), data: {'series': _serverId});
  }

  @override
  Future<void> unfollow() async {
    await _httpClient.delete(_httpClient.config.generateApiUri('/series/$_serverId/follow'));
    follow = null;
  }

  @override
  Future<SeriesSuggestions?> suggestions() async {
    Uri uri = _httpClient.config.generateApiUri('/series/$_serverId/recommendations');
    Response res = await _httpClient.get(uri);
    return SeriesSuggestions.fromJson(jsonBody(res), _httpClient);
  }

  @override
  Future<SeriesReviews?> reviews({int page = 1, int perPage = 10}) async {
    Uri uri = _httpClient.config.generateApiUri(
      '/series/$_serverId/reviews',
      queryParameters: {'page': page, 'per_page': perPage},
    );
    Response res = await _httpClient.get(uri);
    return SeriesReviews.fromJson(jsonBody(res));
  }

  @override
  Future<SeriesDetails?> details() async {
    Uri uri = _httpClient.config.generateApiUri('/series/$_serverId');
    Response res = await _httpClient.get(uri);
    final details = SeriesDetails.fromJson(jsonBody(res)['series'] as Map, _httpClient);
    // reading may have followed the series since the list was loaded (#31)
    follow = details.follow;
    return details;
  }

  @override
  Future<Uint8List?> cover({int? maxWidth, int? maxHeight}) async {
    if (!hasCover) return null;
    Uri uri = _httpClient.config.generateApiUri(
        '/series/$_serverId/cover',
        queryParameters: {'max-width': maxWidth, 'max-hight': maxHeight}
    );
    return _httpClient.getBytes(uri, headers: {'Accept': 'image/*'});
  }

  static Future<List<Series>> getAll(CacheController cacheController, KuebikoHttpClient httpClient) async {
    Uri uri = httpClient.config.generateApiUri('/series');
    Response res = await httpClient.get(uri);
    List seriesRaw = jsonBody(res)['series'] ?? [];
    return seriesRaw.map<Series>((seriesSingle) => KuebikoSeries.fromJson(seriesSingle, cacheController, httpClient)).toList();
  }

  /// [genre] is a comma separated list ([genres] wins), [type] e.g. `Manga` ([bookType] wins).
  static Future<Series> create({
    required String name,
    String? author,
    String? description,
    int? numberOfVolumes,
    String? publisher,
    String? language,
    String? genre,
    int? ageRating,
    String? type,
    List<String> locked = const [],
    List<String>? genres,
    String? ageRatingText,
    BookType? bookType,
    required CacheController cacheController,
    required KuebikoHttpClient httpClient
  }) async {
    List<String>? genreList = genres ?? stringList(genre);
    String? ageRatingValue = ageRatingText ?? ageRating?.toString();
    String? typeValue = bookType?.value ?? type;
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
          'genre': genreList,
          'age_rating': ageRatingValue,
          'type': typeValue,
          'locked': locked
        })
    );
    Series series = KuebikoSeries._raw(
        jsonBody(res)['series'].toString(),
        name,
        author,
        description,
        numberOfVolumes,
        publisher,
        language,
        genreList ?? [],
        ageRatingValue,
        typeValue,
        List.of(locked),
        cacheController,
        httpClient
    );
    await cacheController.seriesCache.update();
    return series;
  }

  @override
  Future<void> setSourceIds(Map<String, int?> ids) async {
    Uri uri = _httpClient.config.generateApiUri('/series/update');
    await _httpClient.put(uri, data: {'series': _serverId, 'locked': _locked, ...ids});
  }

  Future<void> update() async {
    Uri uri = _httpClient.config.generateApiUri('/series/update');
    await _httpClient.put(
        uri,
        data: withoutNulls({
          'series': _serverId,
          'name': _name,
          'author': _author,
          'description': _description,
          'number_of_volumes': _numberOfVolumes,
          'publisher': _publisher,
          'language': _language,
          'genre': _genre,
          'age_rating': _ageRating,
          'type': _type,
          'locked': _locked
        })
    );
  }

  Future<void> delete() async {
    Uri uri = _httpClient.config.generateApiUri(
        '/series/delete',
        queryParameters: {
          'series': _serverId
        }
    );
    await _httpClient.delete(uri);
    await _cacheController.seriesCache.update();
  }

  Future<List<Book>> books(BookSorting sorting, SortingDirection direction) async {
    Uri uri = _httpClient.config.generateApiUri(
        '/series/' + _id + '/books',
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
  String get id => _id;

  @override
  String get name => _name;

  @override
  String? get author => _author;

  @override
  String get description => _description ?? '';

  @override
  int? get numberOfVolumes => _numberOfVolumes;

  @override
  String get publisher => _publisher ?? '';

  @override
  String get language => _language ?? '';

  @override
  String get genre => _genre.join(', ');

  @override
  List<String> get genres => List.unmodifiable(_genre);

  @override
  int? get ageRating => _ageRating == null ? null : int.tryParse(_ageRating!);

  @override
  String? get ageRatingText => _ageRating;

  @override
  String get type => _type ?? '';

  @override
  BookType? get bookType => BookType.fromValue(_type);

  @override
  List<String> get locked => List.unmodifiable(_locked);

  @override
  set locked(List<String> fields) => _locked = List.of(fields);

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
  set description(String description) {
    this._description = description;
    this.lockDescription();
  }

  @override
  set numberOfVolumes(int? numberOfVolumes) {
    this._numberOfVolumes = numberOfVolumes;
    this.lockNumberOfVolumes();
  }

  @override
  set publisher(String publisher) {
    this._publisher = publisher;
    this.lockPublisher();
  }

  @override
  set language(String language) {
    this._language = language;
    this.lockLanguage();
  }

  @override
  set genre(String genre) => genres = stringList(genre) ?? [];

  @override
  set genres(List<String> genres) {
    this._genre = List.of(genres);
    this.lockGenre();
  }

  @override
  set ageRating(int? ageRating) => ageRatingText = ageRating?.toString();

  @override
  set ageRatingText(String? ageRating) {
    this._ageRating = ageRating;
    this.lockAgeRating();
  }

  @override
  set type(String type) {
    this._type = type;
    this.lockType();
  }

  @override
  set bookType(BookType? type) {
    this._type = type?.value;
    this.lockType();
  }
}
