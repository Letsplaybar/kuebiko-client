
/// Formats a book can be downloaded or converted to.
enum Formats {
  epub,
  @Deprecated('Not supported by the server anymore, use cbz')
  ebz,
  pdf,
  @Deprecated('Not supported by the server anymore')
  azw3,
  cbz
}
