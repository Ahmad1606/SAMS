import 'package:sams/model/repository/data_store.dart';
import 'package:sams/model/models.dart';

/// In-app notifications used by all four modules (SRS 1.3).
class NotificationController {
  final DataStore db;
  final void Function() _changed;

  NotificationController(this.db, this._changed);

  void send(String userId, String title, String body, {NotifType type = NotifType.info}) {
    if (!db.users.containsKey(userId)) return;
    db.notifications.add(AppNotification(
      id: db.nextId('N'),
      userId: userId,
      title: title,
      body: body,
      time: DateTime.now(),
      type: type,
    ));
    _changed();
  }

  void sendToRole(UserRole role, String title, String body, {NotifType type = NotifType.info}) {
    for (final u in db.usersWithRole(role).where((u) => u.active)) {
      send(u.id, title, body, type: type);
    }
  }

  List<AppNotification> forUser(String userId) =>
      db.notifications.where((n) => n.userId == userId).toList()
        ..sort((a, b) => b.time.compareTo(a.time));

  int unreadCount(String userId) =>
      db.notifications.where((n) => n.userId == userId && !n.read).length;

  void markAllRead(String userId) {
    var changed = false;
    for (final n in db.notifications) {
      if (n.userId == userId && !n.read) {
        n.read = true;
        changed = true;
      }
    }
    if (changed) _changed();
  }
}
