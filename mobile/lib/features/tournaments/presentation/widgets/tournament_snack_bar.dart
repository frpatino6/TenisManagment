import 'package:flutter/material.dart';

/// SnackBar that tells success and failure apart with theme color pairs.
SnackBar tournamentSnackBar(
  BuildContext context,
  String message, {
  bool isError = false,
  SnackBarBehavior? behavior,
  Duration duration = const Duration(seconds: 4),
}) {
  final colors = Theme.of(context).colorScheme;

  return SnackBar(
    content: Text(
      message,
      style: TextStyle(color: isError ? colors.onError : colors.onPrimary),
    ),
    backgroundColor: isError ? colors.error : colors.primary,
    behavior: behavior,
    duration: duration,
  );
}
