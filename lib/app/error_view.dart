import 'package:flutter/foundation.dart';
import 'package:run4share/app/material.dart';
import 'package:run4share/features/analytics/analytics.dart';

/// Release builds: what replaces a widget that failed to build. Debug and
/// profile builds keep Flutter's red error box, which helps fixing it.
///
/// It may be built outside the app's theme and localisations, so it uses
/// neither; just a calm grey box with an icon.
Widget releaseErrorView(FlutterErrorDetails details) => const _BrokenPart();

class _BrokenPart extends StatelessWidget {
  const _BrokenPart();

  @override
  Widget build(BuildContext context) {
    return const ColoredBox(
      color: Color(0x14000000),
      child: Center(
        child: Padding(
          padding: EdgeInsets.all(12),
          child: Icon(
            Icons.error_outline,
            color: Color(0xFF6B6762),
            semanticLabel: 'Something went wrong here',
          ),
        ),
      ),
    );
  }
}

/// Where uncaught errors also go: Crashlytics once Firebase is set up and
/// the person has allowed reports (`main()` sets it); nothing otherwise.
Analytics errorReporter = const NoAnalytics();

/// Logs errors nothing else caught instead of letting them pass silently,
/// and passes them to [errorReporter]. Native crashes are caught by
/// Crashlytics itself (and Google Play's crash reports).
void installErrorHandlers() {
  if (kReleaseMode) ErrorWidget.builder = releaseErrorView;
  final present = FlutterError.onError;
  FlutterError.onError = (details) {
    present?.call(details);
    errorReporter.recordError(details.exception, details.stack);
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    debugPrint('Uncaught error: $error\n$stack');
    errorReporter.recordError(error, stack);
    return true;
  };
}
