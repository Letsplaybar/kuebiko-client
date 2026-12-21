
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
