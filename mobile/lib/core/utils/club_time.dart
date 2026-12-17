/// Booking times are the club's wall-clock time labelled as UTC, so "now" must
/// be expressed the same way before comparing against them.
DateTime clubNow([DateTime? now]) {
  final local = (now ?? DateTime.now()).toLocal();
  return DateTime.utc(
    local.year,
    local.month,
    local.day,
    local.hour,
    local.minute,
    local.second,
    local.millisecond,
    local.microsecond,
  );
}
