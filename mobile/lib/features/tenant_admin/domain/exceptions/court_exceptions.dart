import '../../../../core/exceptions/app_exception.dart';
import '../models/court_block_model.dart';

class CourtHasFutureBookingsException extends AppException {
  const CourtHasFutureBookingsException(super.message)
    : super(code: 'COURT_HAS_FUTURE_BOOKINGS');
}

class CourtBlockConflictException extends AppException {
  final List<BlockConflictModel> conflicts;

  const CourtBlockConflictException(super.message, this.conflicts)
    : super(code: 'COURT_BLOCK_CONFLICT');
}
