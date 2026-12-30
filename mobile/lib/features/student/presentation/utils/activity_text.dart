import '../../../../core/utils/currency_utils.dart';

final _namelessProfessor = RegExp(r'^\s*Profesor\s*(-\s*|$)');

String activityDescription(String description) =>
    CurrencyUtils.formatAmountsInText(
      description.replaceFirst(_namelessProfessor, ''),
    );
