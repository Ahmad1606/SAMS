enum NotifType { info, success, warning, error }

class AppNotification {
  final String id;
  final String userId;
  final String title;
  final String body;
  final DateTime time;
  final NotifType type;
  bool read;

  AppNotification({
    required this.id,
    required this.userId,
    required this.title,
    required this.body,
    required this.time,
    this.type = NotifType.info,
    this.read = false,
  });
}
