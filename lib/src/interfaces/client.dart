import '../../kuebiko_client.dart';

abstract interface class Client {
  // Returns the Kuebiko Config
  KuebikoConfig getConfig();
  bool getInitialized();

  Future<List<Book>> getBooks(BookSorting sorting, SortingDirection sortingDirection);

  Future<List<Library>> getLibraries();

  Future<Library> createLibrary(String name, String path);

  Future<void> createFolder(String path);
  Future<List<String>> getFolderContent([String? path]);

  Future<Task> scanAll();

  Future<Task> renewMetadataAll();

  Future<Series> createSeries({
    required String name,
    String? author,
    String? description,
    int? numberOfVolumes,
    String? publisher,
    String? language,
    List<String>? genre,
    String? ageRating,
    BookType? type,
    List<String> locked
  });

  Future<List<Series>> getAllSeries();

  Future<String> status();

  Future<ServerStatus> serverStatus();

  Future<DocumentationLinks> docs();

  Settings getSettings();

  Future<User> currentUser();

  Future<List<User>> getUsers();

  /// Removes the API key of this device (logout).
  Future<void> delete();

  Future<User> createUser(
      String email,
      String name,
      String password,
      List<String> role,
      [String? anilistName,
      String? anilistToken]
  );
}
