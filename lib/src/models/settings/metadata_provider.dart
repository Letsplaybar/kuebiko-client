
enum MetadataProvider {
  anilist('anilist'),
  googleBooks('google_books'),
  openlibrary('openlibrary');

  final String value;

  const MetadataProvider(this.value);

  static MetadataProvider? fromValue(dynamic value) {
    for (MetadataProvider provider in MetadataProvider.values) {
      if (provider.value == value) {
        return provider;
      }
    }
    return null;
  }
}
