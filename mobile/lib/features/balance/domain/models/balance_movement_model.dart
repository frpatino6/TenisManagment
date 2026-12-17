class BalanceMovementModel {
  final String id;
  final String type;
  final double amount;
  final double balanceBefore;
  final double balanceAfter;
  final DateTime createdAt;
  final String? reason;
  final String? method;
  final String? note;
  final String? createdByName;

  const BalanceMovementModel({
    required this.id,
    required this.type,
    required this.amount,
    required this.balanceBefore,
    required this.balanceAfter,
    required this.createdAt,
    this.reason,
    this.method,
    this.note,
    this.createdByName,
  });

  factory BalanceMovementModel.fromJson(Map<String, dynamic> json) {
    return BalanceMovementModel(
      id: json['id'] as String,
      type: json['type'] as String,
      amount: (json['amount'] as num).toDouble(),
      balanceBefore: (json['balanceBefore'] as num).toDouble(),
      balanceAfter: (json['balanceAfter'] as num).toDouble(),
      createdAt: DateTime.parse(json['createdAt'] as String),
      reason: json['reason'] as String?,
      method: json['method'] as String?,
      note: json['note'] as String?,
      createdByName: json['createdByName'] as String?,
    );
  }
}

class BalanceMovementPage {
  final int page;
  final int total;
  final List<BalanceMovementModel> items;

  const BalanceMovementPage({
    required this.page,
    required this.total,
    required this.items,
  });

  factory BalanceMovementPage.fromResponse(Map<String, dynamic> response) {
    final data = response['data'] as Map<String, dynamic>;
    return BalanceMovementPage(
      page: data['page'] as int,
      total: data['total'] as int,
      items: (data['items'] as List<dynamic>)
          .cast<Map<String, dynamic>>()
          .map(BalanceMovementModel.fromJson)
          .toList(),
    );
  }
}
