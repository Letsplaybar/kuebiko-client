import 'package:kuebiko_client/src/caches/library_cache.dart';
import 'package:kuebiko_client/src/caches/series_cache.dart';
import 'package:kuebiko_client/src/interfaces/cache_controller.dart';
import 'package:kuebiko_client/src/kuebiko_http_client.dart';

import '../interfaces/library_cache.dart';
import '../interfaces/series_cache.dart';

class KuebikoCacheController implements CacheController {
  late final LibraryCache _libraryCache;
  late final SeriesCache _seriesCache;
  final KuebikoHttpClient _httpClient;

  KuebikoCacheController(this._httpClient){
    this._libraryCache = KuebikoLibraryCache(this, _httpClient);
    this._seriesCache = KuebikoSeriesCache(this, _httpClient);
  }

  LibraryCache get libraryCache => _libraryCache;

  SeriesCache get seriesCache => _seriesCache;
}
