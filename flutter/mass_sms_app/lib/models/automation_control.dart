enum AutomationStatus {
  RUNNING,
  PAUSED,
  STOPPED,
  SCHEDULED_STOP,
  EMERGENCY_STOP,
  GRACEFUL_STOP,
}

enum StopMode {
  IMMEDIATE,
  GRACEFUL,
  EMERGENCY,
  SCHEDULED,
}

class StopCondition {
  final String type;
  final double threshold;
  final String action;

  StopCondition({
    required this.type,
    required this.threshold,
    required this.action,
  });

  factory StopCondition.fromJson(Map<String, dynamic> json) {
    return StopCondition(
      type: json['type'],
      threshold: (json['threshold'] as num).toDouble(),
      action: json['action'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'type': type,
      'threshold': threshold,
      'action': action,
    };
  }
}

class AutomationControl {
  final int id;
  final int sellerId;
  final AutomationStatus status;
  final DateTime? scheduledStart;
  final DateTime? scheduledStop;
  final List<StopCondition> stopConditions;
  final DateTime? lastStarted;
  final DateTime? lastStopped;
  final String? lastStartedBy;
  final String? lastStoppedBy;

  AutomationControl({
    required this.id,
    required this.sellerId,
    required this.status,
    this.scheduledStart,
    this.scheduledStop,
    this.stopConditions = const [],
    this.lastStarted,
    this.lastStopped,
    this.lastStartedBy,
    this.lastStoppedBy,
  });

  factory AutomationControl.fromJson(Map<String, dynamic> json) {
    return AutomationControl(
      id: json['id'],
      sellerId: json['sellerId'],
      status: AutomationStatus.values.firstWhere(
        (e) => e.toString().split('.').last == json['status'],
        orElse: () => AutomationStatus.STOPPED,
      ),
      scheduledStart: json['scheduledStart'] != null
          ? DateTime.parse(json['scheduledStart'])
          : null,
      scheduledStop: json['scheduledStop'] != null
          ? DateTime.parse(json['scheduledStop'])
          : null,
      stopConditions: (json['stopConditions'] as List<dynamic>?)
              ?.map((e) => StopCondition.fromJson(e))
              .toList() ??
          [],
      lastStarted: json['lastStarted'] != null
          ? DateTime.parse(json['lastStarted'])
          : null,
      lastStopped: json['lastStopped'] != null
          ? DateTime.parse(json['lastStopped'])
          : null,
      lastStartedBy: json['lastStartedBy'],
      lastStoppedBy: json['lastStoppedBy'],
    );
  }
}

class AutomationLog {
  final int id;
  final String action;
  final String? reason;
  final String triggeredBy;
  final DateTime createdAt;

  AutomationLog({
    required this.id,
    required this.action,
    this.reason,
    required this.triggeredBy,
    required this.createdAt,
  });

  factory AutomationLog.fromJson(Map<String, dynamic> json) {
    return AutomationLog(
      id: json['id'],
      action: json['action'],
      reason: json['reason'],
      triggeredBy: json['triggeredBy'],
      createdAt: DateTime.parse(json['createdAt']),
    );
  }
}
