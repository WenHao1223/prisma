import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'app.dart';
import 'services/notifications_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Never block first frame on optional plugin initialization.
  _initializeOptionalServices();

  runApp(const FinancialApp());
}

Future<void> _initializeOptionalServices() async {
  // flutter_local_notifications has no web implementation.
  if (kIsWeb) return;

  try {
    await NotificationService.init();
  } catch (e, s) {
    // Keep app startup resilient and log for debugging.
    FlutterError.reportError(
      FlutterErrorDetails(
        exception: e,
        stack: s,
        library: 'startup',
        context: ErrorDescription('while initializing notifications'),
      ),
    );
  }
}
