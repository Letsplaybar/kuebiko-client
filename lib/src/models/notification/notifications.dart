import 'package:dio/dio.dart';

import '../../json.dart';
import '../../kuebiko_http_client.dart';
import 'kuebiko_notification.dart';
import 'notification_list.dart';
import 'notification_preferences.dart';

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
