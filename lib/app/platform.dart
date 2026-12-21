import 'package:flutter/foundation.dart';

/// Build with `--dart-define=FIELDOPS_MOBILE=true` to see the phone app in a
/// browser (demos, screenshots, design reviews).
const _forceMobile = bool.fromEnvironment('FIELDOPS_MOBILE');

/// True when FieldOps runs as the Android or iOS app. Customers and
/// technicians then get the phone app from the Customer App and Technician
/// App designs; dispatchers keep the console, which adapts to any width.
bool get runsAsMobileApp =>
    _forceMobile ||
    (!kIsWeb && (defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS));
