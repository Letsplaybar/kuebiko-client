import '../../json.dart';

/// The MangaBaka account of the signed-in user (#51, #76), linked with OAuth; the server keeps and renews the tokens and
/// never gives them out.
class MangabakaLink {
  const MangabakaLink({
    this.configured = false,
    this.connected = false,
    this.name,
    this.personalToken = false,
    this.expired = false,
    this.expiresSoon = false,
    this.syncTo = true,
    this.syncFrom = true,
    this.lastSyncAt,
    this.lastSyncResult,
    this.pending = 0,
    this.failed = 0,
  });

  /// An admin has entered the application at MangaBaka; without it nobody can link.
  final bool configured;

  final bool connected;

  /// The MangaBaka name of the linked account.
  final String? name;

  /// Linked with a personal token before OAuth (#51): it runs out after a year; linking again switches to OAuth.
  final bool personalToken;

  /// The link ran out or MangaBaka refused it: link again.
  final bool expired;

  /// A personal token runs out within a month.
  final bool expiresSoon;

  /// Reading progress goes to MangaBaka, and what MangaBaka has is taken over as read (#52); on until switched off.
  final bool syncTo;
  final bool syncFrom;

  /// When MangaBaka was last read, and how that went in a few words.
  final String? lastSyncAt;
  final String? lastSyncResult;

  /// Series whose progress waits to be sent, and series that could not be sent after repeated tries.
  final int pending;
  final int failed;

  factory MangabakaLink.fromJson(Map json) => MangabakaLink(
        configured: json['configured'] == true,
        connected: json['connected'] == true,
        name: json['name']?.toString(),
        personalToken: json['personal_token'] == true,
        expired: json['expired'] == true,
        expiresSoon: json['expires_soon'] == true,
        syncTo: json['sync_to'] != false,
        syncFrom: json['sync_from'] != false,
        lastSyncAt: json['last_sync_at']?.toString(),
        lastSyncResult: json['last_sync_result']?.toString(),
        pending: toInt(json['pending']) ?? 0,
        failed: toInt(json['failed']) ?? 0,
      );
}
