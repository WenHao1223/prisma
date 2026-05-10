enum AlertType {
  warning,
  praise,
  risk,
  reminder,
  achievement,
  insight,
}

class SmartNotification {
  final String title;
  final String body;
  final AlertType type;
  final int priority;
  final DateTime timestamp;

  SmartNotification({
    required this.title,
    required this.body,
    required this.type,
    required this.priority,
    required this.timestamp,
  });
}