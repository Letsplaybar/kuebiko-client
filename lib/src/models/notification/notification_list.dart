import 'kuebiko_notification.dart';

/// The list of notifications and how many are unread.
class NotificationList {
  const NotificationList({required this.notifications, required this.unread});

  final List<KuebikoNotification> notifications;
  final int unread;
}
