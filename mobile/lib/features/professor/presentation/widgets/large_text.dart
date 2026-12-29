import 'package:flutter/widgets.dart';

bool isLargeText(BuildContext context) =>
    MediaQuery.textScalerOf(context).scale(14) > 14 * 1.15;
