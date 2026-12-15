import '../../../../core/validation/model_validator.dart';

/// What would happen to the student's money if the booking were cancelled now.
class CancellationPreviewModel {
  final bool allowed;
  final String? reason;
  final bool withinWindow;
  final int windowHours;
  final double paidAmount;
  final double refundAmount;

  const CancellationPreviewModel({
    required this.allowed,
    this.reason,
    required this.withinWindow,
    required this.windowHours,
    required this.paidAmount,
    required this.refundAmount,
  });

  factory CancellationPreviewModel.fromJson(Map<String, dynamic> json) {
    return CancellationPreviewModel(
      allowed: json['allowed'] as bool? ?? false,
      reason: json['reason'] as String?,
      withinWindow: json['withinWindow'] as bool? ?? false,
      windowHours: (json['windowHours'] as num?)?.toInt() ?? 24,
      paidAmount: ModelValidator.parseDouble(
        json['paidAmount'],
        'paidAmount',
        defaultValue: 0.0,
      ),
      refundAmount: ModelValidator.parseDouble(
        json['refundAmount'],
        'refundAmount',
        defaultValue: 0.0,
      ),
    );
  }
}

class CancellationResultModel {
  final String bookingId;
  final String status;
  final double refundedAmount;
  final bool withinWindow;

  const CancellationResultModel({
    required this.bookingId,
    required this.status,
    required this.refundedAmount,
    required this.withinWindow,
  });

  factory CancellationResultModel.fromJson(Map<String, dynamic> json) {
    return CancellationResultModel(
      bookingId: json['bookingId'] as String? ?? '',
      status: json['status'] as String? ?? 'cancelled',
      refundedAmount: ModelValidator.parseDouble(
        json['refundedAmount'],
        'refundedAmount',
        defaultValue: 0.0,
      ),
      withinWindow: json['withinWindow'] as bool? ?? false,
    );
  }
}
