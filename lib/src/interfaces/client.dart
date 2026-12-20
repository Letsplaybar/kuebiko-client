import '../../kuebiko_client.dart';

abstract interface class Client {
  // Returns the Kuebiko Config
  KuebikoConfig getConfig();
  bool getInitialized();

  Future<List<Book>> getBooks(BookSorting sorting, SortingDirection sortingDirection);

  Future<List<Library>> getLibraries();

  /// [fetchDetails] and [adultContent] are off unless chosen (#65).
  Future<Library> createLibrary(String name, String path, {bool fetchDetails = false, bool adultContent = false});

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
    String? genre,
    int? ageRating,
    String? type,
    List<String> locked,
    List<String>? genres,
    String? ageRatingText,
    BookType? bookType
  });

  Future<List<Series>> getAllSeries();

  Future<String> status();

  Future<ServerStatus> serverStatus();

  /// The URL of the API documentation.
  Future<Uri> docs();

  /// The links to the manual and the API documentation.
  Future<DocumentationLinks> documentationLinks();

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
      String? anilistToken,
      /// The libraries the user sees (#59); none if not given.
      List<int>? libraries,
      /// The libraries the user may upload into (#30); none if not given.
      List<int>? uploadLibraries]
  );
}
