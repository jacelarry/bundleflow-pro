class SmsMenuOption {
  final String id;
  final String optionNumber;
  final String description;
  final double price;
  final String details; // e.g., "250MB valid for 24hrs"

  SmsMenuOption({
    required this.id,
    required this.optionNumber,
    required this.description,
    required this.price,
    required this.details,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'optionNumber': optionNumber,
      'description': description,
      'price': price,
      'details': details,
    };
  }

  factory SmsMenuOption.fromJson(Map<String, dynamic> json) {
    return SmsMenuOption(
      id: json['id'],
      optionNumber: json['optionNumber'],
      description: json['description'],
      price: json['price'],
      details: json['details'],
    );
  }

  String toMenuText() {
    return '$optionNumber. $description - KES $price\n   $details';
  }
}

class SmsMenu {
  final String id;
  final String name;
  final String headerMessage;
  final List<SmsMenuOption> options;
  final String footerMessage;
  final String tillNumber; // M-Pesa Till Number for payments
  final DateTime createdAt;

  SmsMenu({
    required this.id,
    required this.name,
    required this.headerMessage,
    required this.options,
    required this.footerMessage,
    required this.tillNumber,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'headerMessage': headerMessage,
      'options': options.map((o) => o.toJson()).toList(),
      'footerMessage': footerMessage,
      'tillNumber': tillNumber,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory SmsMenu.fromJson(Map<String, dynamic> json) {
    return SmsMenu(
      id: json['id'],
      name: json['name'],
      headerMessage: json['headerMessage'],
      options: (json['options'] as List)
          .map((o) => SmsMenuOption.fromJson(o))
          .toList(),
      footerMessage: json['footerMessage'],
      tillNumber: json['tillNumber'],
      createdAt: DateTime.parse(json['createdAt']),
    );
  }

  String buildFullMessage() {
    final buffer = StringBuffer();
    buffer.writeln(headerMessage);
    buffer.writeln();
    
    for (final option in options) {
      buffer.writeln(option.toMenuText());
    }
    
    buffer.writeln();
    buffer.writeln(footerMessage);
    buffer.writeln();
    buffer.writeln('Reply with option number (e.g., 1)');
    
    return buffer.toString();
  }
}

class SmsInteraction {
  final String id;
  final String phoneNumber;
  final String menuId;
  final String? selectedOption;
  final String status; // 'pending', 'option_selected', 'payment_sent', 'completed', 'expired'
  final DateTime createdAt;
  final DateTime? updatedAt;
  final String? paymentReference;

  SmsInteraction({
    required this.id,
    required this.phoneNumber,
    required this.menuId,
    this.selectedOption,
    required this.status,
    DateTime? createdAt,
    this.updatedAt,
    this.paymentReference,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'phoneNumber': phoneNumber,
      'menuId': menuId,
      'selectedOption': selectedOption,
      'status': status,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt?.toIso8601String(),
      'paymentReference': paymentReference,
    };
  }

  factory SmsInteraction.fromJson(Map<String, dynamic> json) {
    return SmsInteraction(
      id: json['id'],
      phoneNumber: json['phoneNumber'],
      menuId: json['menuId'],
      selectedOption: json['selectedOption'],
      status: json['status'],
      createdAt: DateTime.parse(json['createdAt']),
      updatedAt: json['updatedAt'] != null 
          ? DateTime.parse(json['updatedAt']) 
          : null,
      paymentReference: json['paymentReference'],
    );
  }

  SmsInteraction copyWith({
    String? selectedOption,
    String? status,
    DateTime? updatedAt,
    String? paymentReference,
  }) {
    return SmsInteraction(
      id: id,
      phoneNumber: phoneNumber,
      menuId: menuId,
      selectedOption: selectedOption ?? this.selectedOption,
      status: status ?? this.status,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      paymentReference: paymentReference ?? this.paymentReference,
    );
  }
}
