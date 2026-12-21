import 'package:dio/dio.dart';

import '../json.dart';
import '../kuebiko_http_client.dart';
import 'release.dart';

/// Something the user is told (#19), from [Notifications.list]. For now new volumes of followed series on the
/// server; a volume of many that arrived together is one entry with [count].
class KuebikoNotification {
  const KuebikoNotification({
    required this.id,
    required this.kind,
    this.seriesId,
    this.seriesName,
    this.libraryId,
    this.ebookId,
    this.title,
    this.count = 1,
    this.read = false,
    this.createdAt,
    this.release,
  });

  /// For [isRelease] and [isAnnouncement] the volume in shops (#32).
  final ReleaseVolume? release;

  final int id;

  /// `new_volumes`; other kinds may follow, so show unknown ones in a neutral way.
  final String kind;
  final int? seriesId;
  final String? seriesName;
  final int? libraryId;

  /// The newest volume of the entry.
  final int? ebookId;
  final String? title;

  /// How many volumes arrived together.
  final int count;
  final bool read;

  /// When the entry was written or last extended (UTC).
  final DateTime? createdAt;

  bool get isNewVolumes => kind == 'new_volumes';

  /// A volume is out in shops (#32).
  bool get isRelease => kind == 'release';

  /// A volume is announced (#32).
  bool get isAnnouncement => kind == 'announcement';

  factory KuebikoNotification.fromJson(Map json) {
    final series = json['series'];
    return KuebikoNotification(
      id: toInt(json['id']) ?? 0,
      kind: json['kind']?.toString() ?? '',
      seriesId: series is Map ? toInt(series['id']) : null,
      seriesName: series is Map ? series['name']?.toString() : null,
      libraryId: toInt(json['library_id']),
      ebookId: toInt(json['ebook_id']),
      title: json['title']?.toString(),
      count: toInt(json['count']) ?? 1,
      read: json['read'] == true,
      createdAt: DateTime.tryParse('${json['created_at'] ?? ''}'.replaceFirst(' ', 'T') + 'Z'),
      release: ReleaseVolume.fromJson(json['release']),
    );
  }

  KuebikoNotification asRead() => KuebikoNotification(
    id: id,
    kind: kind,
    seriesId: seriesId,
    seriesName: seriesName,
    libraryId: libraryId,
    ebookId: ebookId,
    title: title,
    count: count,
    read: true,
    createdAt: createdAt,
    release: release,
  );
}

/// The list of notifications and how many are unread.
class NotificationList {
  const NotificationList({required this.notifications, required this.unread});

  final List<KuebikoNotification> notifications;
  final int unread;
}

/// The preferences about notifications.
class NotificationPreferences {
  const NotificationPreferences({this.email = false, this.mailAvailable = false, this.announcements = false});

  /// Volumes that are announced but not out yet are told too (#32).
  final bool announcements;

  /// Notifications come by e-mail too, summed up.
  final bool email;

  /// The server can send mail; without it the option is greyed out.
  final bool mailAvailable;
}

/// Notifications (#19); only Kuebiko servers offer them.
class Notifications {
  Notifications(this._httpClient);

  final KuebikoHttpClient _httpClient;

  Uri _uri(String path) => _httpClient.config.generateApiUri(path);

  /// The latest first, with the number of unread ones.
  Future<NotificationList> list() async {
    Response res = await _httpClient.get(_uri('/notifications'));
    final body = jsonBody(res);
    final raw = (body['notifications'] as List?) ?? [];
    return NotificationList(
      notifications: raw.map((entry) => KuebikoNotification.fromJson(entry as Map)).toList(),
      unread: toInt(body['unread']) ?? 0,
    );
  }

  /// Only the number, cheap enough to ask now and then.
  Future<int> unread() async {
    Response res = await _httpClient.get(_uri('/notifications/unread'));
    return toInt(jsonBody(res)['unread']) ?? 0;
  }

  /// Marks one as read; returns how many are unread now.
  Future<int> markRead(int id) async {
    Response res = await _httpClient.put(_uri('/notifications/$id/read'));
    return toInt(jsonBody(res)['unread']) ?? 0;
  }

  Future<void> markAllRead() async {
    await _httpClient.put(_uri('/notifications/read'));
  }

  /// Deletes one; returns how many are unread now.
  Future<int> delete(int id) async {
    Response res = await _httpClient.delete(_uri('/notifications/$id'));
    return toInt(jsonBody(res)['unread']) ?? 0;
  }

  Future<void> deleteAll() async {
    await _httpClient.delete(_uri('/notifications'));
  }

  Future<NotificationPreferences> preferences() async {
    Response res = await _httpClient.get(_uri('/user/preferences'));
    final prefs = (jsonBody(res)['preferences'] as Map?) ?? const {};
    return NotificationPreferences(
      email: prefs['email_notifications'] == true,
      mailAvailable: prefs['mail_available'] == true,
      announcements: prefs['announcements'] == true,
    );
  }

  Future<void> setAnnouncements(bool on) async {
    await _httpClient.put(_uri('/user/preferences'), data: {'announcements': on});
  }

  Future<void> setEmail(bool on) async {
    await _httpClient.put(_uri('/user/preferences'), data: {'email_notifications': on});
  }
}
