
/// Sources of series data (#50, #34). In the settings they come in the order they are asked (#64); one that is not
/// in the list is off.
enum SeriesSource {
  anilist('anilist'),
  anisearch('anisearch'),
  mangabaka('mangabaka');

  final String value;

  const SeriesSource(this.value);

  static SeriesSource? fromValue(dynamic value) {
    for (SeriesSource source in SeriesSource.values) {
      if (source.value == value) {
        return source;
      }
    }
    return null;
  }
}
