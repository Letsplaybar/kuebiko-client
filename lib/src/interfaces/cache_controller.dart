import 'library_cache.dart';
import 'series_cache.dart';

abstract interface class CacheController {
  LibraryCache get libraryCache;

  SeriesCache get seriesCache;
}
