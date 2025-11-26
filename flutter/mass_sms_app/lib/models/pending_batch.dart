class PendingBatch {
  final String id;
  final String message;
  final List<String> phoneNumbers;
  final DateTime createdAt;
  final String status; // 'pending', 'completed', 'failed'
  final int totalContacts;
  final int sentCount;
  final int failedCount;
  final String method; // 'phone' or 'api'

  PendingBatch({
    required this.id,
    required this.message,
    required this.phoneNumbers,
    required this.createdAt,
    required this.status,
    required this.totalContacts,
    required this.sentCount,
    required this.failedCount,
    required this.method,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'message': message,
      'phoneNumbers': phoneNumbers,
      'createdAt': createdAt.toIso8601String(),
      'status': status,
      'totalContacts': totalContacts,
      'sentCount': sentCount,
      'failedCount': failedCount,
      'method': method,
    };
  }

  factory PendingBatch.fromJson(Map<String, dynamic> json) {
    return PendingBatch(
      id: json['id'] as String,
      message: json['message'] as String,
      phoneNumbers: List<String>.from(json['phoneNumbers'] as List),
      createdAt: DateTime.parse(json['createdAt'] as String),
      status: json['status'] as String,
      totalContacts: json['totalContacts'] as int,
      sentCount: json['sentCount'] as int,
      failedCount: json['failedCount'] as int,
      method: json['method'] as String,
    );
  }

  PendingBatch copyWith({
    String? id,
    String? message,
    List<String>? phoneNumbers,
    DateTime? createdAt,
    String? status,
    int? totalContacts,
    int? sentCount,
    int? failedCount,
    String? method,
  }) {
    return PendingBatch(
      id: id ?? this.id,
      message: message ?? this.message,
      phoneNumbers: phoneNumbers ?? this.phoneNumbers,
      createdAt: createdAt ?? this.createdAt,
      status: status ?? this.status,
      totalContacts: totalContacts ?? this.totalContacts,
      sentCount: sentCount ?? this.sentCount,
      failedCount: failedCount ?? this.failedCount,
      method: method ?? this.method,
    );
  }
}
