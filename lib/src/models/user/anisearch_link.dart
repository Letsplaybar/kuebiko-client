import '../../json.dart';

/// The aniSearch account of the signed-in user (#35).
class AnisearchLink {
  const AnisearchLink({
    this.configured = false,
    this.connected = false,
    this.name,
    this.expired = false,
    this.syncTo = true,
    this.syncFrom = true,
    this.lastSyncAt,
    this.lastSyncResult,
    this.pending = 0,
    this.failed = 0,
  });

  /// An admin has entered the application at aniSearch; without it nobody can link.
  final bool configured;

  final bool connected;

  /// The aniSearch name of the linked account.
  final String? name;

  /// The refresh token ran out or aniSearch refused it: link again.
  final bool expired;

  /// Reading progress goes to aniSearch, and what aniSearch has is taken over as read (#36); on until switched off.
  final bool syncTo;
  final bool syncFrom;

  /// When aniSearch was last read, and how that went in a few words.
  final String? lastSyncAt;
  final String? lastSyncResult;

  /// Series whose progress waits to be sent, and series that could not be sent after repeated tries.
  final int pending;
  final int failed;

  factory AnisearchLink.fromJson(Map json) => AnisearchLink(
        configured: json['configured'] == true,
        connected: json['connected'] == true,
        name: json['name']?.toString(),
        expired: json['expired'] == true,
        syncTo: json['sync_to'] != false,
        syncFrom: json['sync_from'] != false,
        lastSyncAt: json['last_sync_at']?.toString(),
        lastSyncResult: json['last_sync_result']?.toString(),
        pending: toInt(json['pending']) ?? 0,
        failed: toInt(json['failed']) ?? 0,
      );
}
