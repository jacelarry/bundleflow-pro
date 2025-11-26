enum UssdCategory {
  DATA,
  MINUTES,
  SMS,
  NIGHT,
  SOCIAL,
  WEEKLY,
  DAILY,
}

enum UssdType {
  simple,
  advanced,
  normal,
}

enum PaymentMode {
  TILL_SIM,
  PERSONAL,
  PAYBILL,
}

class UssdPlan {
  final int? id;
  final String name;
  final UssdCategory category;
  final String? description;
  final String ussdCode;
  final UssdType ussdType;
  final Map<String, dynamic>? ussdSignature;
  final bool signatureEnabled;
  final double sellingPrice;
  final double safaricomPrice;
  final PaymentMode paymentMode;
  final int executeSim;
  final int notificationSim;
  final bool autoRetry;
  final int maxRetries;
  final bool pointsEnabled;
  final int pointsAwarded;
  final int pointsRequired;
  final bool enabled;
  final double profitMargin;
  final int totalPurchases;
  final double successRate;

  UssdPlan({
    this.id,
    required this.name,
    required this.category,
    this.description,
    required this.ussdCode,
    required this.ussdType,
    this.ussdSignature,
    this.signatureEnabled = false,
    required this.sellingPrice,
    required this.safaricomPrice,
    required this.paymentMode,
    this.executeSim = 1,
    this.notificationSim = 1,
    this.autoRetry = false,
    this.maxRetries = 3,
    this.pointsEnabled = true,
    this.pointsAwarded = 1,
    this.pointsRequired = 40,
    this.enabled = true,
    this.profitMargin = 0,
    this.totalPurchases = 0,
    this.successRate = 0,
  });

  factory UssdPlan.fromJson(Map<String, dynamic> json) {
    return UssdPlan(
      id: json['id'],
      name: json['name'],
      category: UssdCategory.values.firstWhere(
        (e) => e.toString().split('.').last == json['category'],
        orElse: () => UssdCategory.DATA,
      ),
      description: json['description'],
      ussdCode: json['ussdCode'],
      ussdType: UssdType.values.firstWhere(
        (e) => e.toString().split('.').last == json['ussdType'],
        orElse: () => UssdType.simple,
      ),
      ussdSignature: json['ussdSignature'],
      signatureEnabled: json['signatureEnabled'] ?? false,
      sellingPrice: (json['sellingPrice'] as num).toDouble(),
      safaricomPrice: (json['safaricomPrice'] as num).toDouble(),
      paymentMode: PaymentMode.values.firstWhere(
        (e) => e.toString().split('.').last == json['paymentMode'],
        orElse: () => PaymentMode.TILL_SIM,
      ),
      executeSim: json['executeSim'] ?? 1,
      notificationSim: json['notificationSim'] ?? 1,
      autoRetry: json['autoRetry'] ?? false,
      maxRetries: json['maxRetries'] ?? 3,
      pointsEnabled: json['pointsEnabled'] ?? true,
      pointsAwarded: json['pointsAwarded'] ?? 1,
      pointsRequired: json['pointsRequired'] ?? 40,
      enabled: json['enabled'] ?? true,
      profitMargin: (json['profitMargin'] as num?)?.toDouble() ?? 0,
      totalPurchases: json['totalPurchases'] ?? 0,
      successRate: (json['successRate'] as num?)?.toDouble() ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'category': category.toString().split('.').last,
      'description': description,
      'ussdCode': ussdCode,
      'ussdType': ussdType.toString().split('.').last,
      'ussdSignature': ussdSignature,
      'signatureEnabled': signatureEnabled,
      'sellingPrice': sellingPrice,
      'safaricomPrice': safaricomPrice,
      'paymentMode': paymentMode.toString().split('.').last,
      'executeSim': executeSim,
      'notificationSim': notificationSim,
      'autoRetry': autoRetry,
      'maxRetries': maxRetries,
      'pointsEnabled': pointsEnabled,
      'pointsAwarded': pointsAwarded,
      'pointsRequired': pointsRequired,
      'enabled': enabled,
    };
  }

  UssdPlan copyWith({
    String? name,
    UssdCategory? category,
    String? description,
    String? ussdCode,
    UssdType? ussdType,
    Map<String, dynamic>? ussdSignature,
    bool? signatureEnabled,
    double? sellingPrice,
    double? safaricomPrice,
    PaymentMode? paymentMode,
    int? executeSim,
    int? notificationSim,
    bool? autoRetry,
    int? maxRetries,
    bool? pointsEnabled,
    int? pointsAwarded,
    int? pointsRequired,
    bool? enabled,
  }) {
    return UssdPlan(
      id: this.id,
      name: name ?? this.name,
      category: category ?? this.category,
      description: description ?? this.description,
      ussdCode: ussdCode ?? this.ussdCode,
      ussdType: ussdType ?? this.ussdType,
      ussdSignature: ussdSignature ?? this.ussdSignature,
      signatureEnabled: signatureEnabled ?? this.signatureEnabled,
      sellingPrice: sellingPrice ?? this.sellingPrice,
      safaricomPrice: safaricomPrice ?? this.safaricomPrice,
      paymentMode: paymentMode ?? this.paymentMode,
      executeSim: executeSim ?? this.executeSim,
      notificationSim: notificationSim ?? this.notificationSim,
      autoRetry: autoRetry ?? this.autoRetry,
      maxRetries: maxRetries ?? this.maxRetries,
      pointsEnabled: pointsEnabled ?? this.pointsEnabled,
      pointsAwarded: pointsAwarded ?? this.pointsAwarded,
      pointsRequired: pointsRequired ?? this.pointsRequired,
      enabled: enabled ?? this.enabled,
      profitMargin: this.profitMargin,
      totalPurchases: this.totalPurchases,
      successRate: this.successRate,
    );
  }
}
