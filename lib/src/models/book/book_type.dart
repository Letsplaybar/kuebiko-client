
enum BookType {
  lightNovel('Light Novel'),
  manga('Manga'),
  comic('Comic'),
  other('Other');

  final String value;

  const BookType(this.value);

  static BookType? fromValue(dynamic value) {
    for (BookType type in BookType.values) {
      if (type.value == value) {
        return type;
      }
    }
    return null;
  }
}
