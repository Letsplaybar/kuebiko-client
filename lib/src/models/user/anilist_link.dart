import '../../json.dart';

/// The AniList account of the signed-in user (#17).
class AnilistLink {
  const AnilistLink({
    this.configured = false,
    this.connected = false,
    this.name,
    this.expired = false,
    this.sync = true,
    this.pending = 0,
    this.failed = 0,
  });

  /// An admin has entered the application at AniList; without it nobody can link.
  final bool configured;

  final bool connected;

  /// The AniList name of the linked account.
  final String? name;

  /// The token ran out or AniList refused it: link again.
  final bool expired;

  /// Reading progress goes to AniList (#18); on until the user switches it off.
  final bool sync;

  /// Series whose progress waits to be sent, and series that could not be sent after repeated tries.
  final int pending;
  final int failed;

  factory AnilistLink.fromJson(Map json) => AnilistLink(
        configured: json['configured'] == true,
        connected: json['connected'] == true,
        name: json['name']?.toString(),
        expired: json['expired'] == true,
        sync: json['sync'] != false,
        pending: toInt(json['pending']) ?? 0,
        failed: toInt(json['failed']) ?? 0,
      );
}
