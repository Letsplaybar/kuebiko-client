import '../interfaces/book.dart';

abstract interface class User {
  static const String roleAdmin = 'Admin';
  static const String roleUser = 'User';

  int get id;
  String get email;
  String get name;

  /// `Admin` and/or `User`
  List<String> get roles;

  /// Only known for the current user.
  String? get anilistName;

  /// Admin, in the list of users: the libraries released to this user (#59). Admins see all anyway.
  /// `null` where the server does not say.
  List<int>? get libraryIds;

  /// Admin: which libraries this user sees; saved with [adminUpdate].
  void set libraryIds(List<int>? libraries);

  /// Admin, in the list of users: the libraries this user may upload into (#30). Admins may everywhere anyway.
  /// `null` where the server does not say.
  List<int>? get uploadLibraryIds;

  /// Admin: where this user may upload; saved with [adminUpdate]. Uploading into a library also releases it.
  void set uploadLibraryIds(List<int>? libraries);

  bool get isAdmin;

  /// Saves the changed fields of the own account; needs the current password.
  /// Roles cannot be changed this way (see [adminUpdate]).
  Future<void> update(String password);

  /// Admin: saves the changed fields (including roles) of this user.
  Future<void> adminUpdate();

  /// Deletes the own account; needs the current password.
  Future<void> delete(String password);

  /// Admin: deletes this user.
  Future<void> adminDelete();

  /// Removes an API key (device) of the current user, see `/v1/devices`.
  Future<void> tokenDelete(int tokenId);

  Future<List<Book>> unreadBooks();

  Future<List<Book>> readingBooks();

  Future<List<Book>> finishedBooks();

  void set roles(List<String> roles);
  void set name(String name);
  void set email(String email);
  void set newPassword(String newPassword);

  /// Changes the AniList account (saved with [update] or [adminUpdate]).
  void setAnilist({String? name, String? token});
}
