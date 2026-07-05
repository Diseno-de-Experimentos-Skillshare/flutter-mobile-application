import 'package:firebase_analytics/firebase_analytics.dart';

class AnalyticsService {
  static final FirebaseAnalytics _analytics = FirebaseAnalytics.instance;

  /// Logs a custom event in Firebase Analytics
  static Future<void> logEvent({
    required String name,
    Map<String, Object>? parameters,
  }) async {
    await _analytics.logEvent(name: name, parameters: parameters);
  }

  /// Sets user properties, useful for segments and A/B test variants
  static Future<void> setUserProperty({
    required String name,
    required String value,
  }) async {
    await _analytics.setUserProperty(name: name, value: value);
  }

  /// Helper to log experiment variant assignment (e.g. for experiment EC-02)
  static Future<void> logExperimentVariant(String experimentId, String variant) async {
    await setUserProperty(name: experimentId, value: variant);
    await logEvent(
      name: 'experiment_assigned',
      parameters: {
        'experiment_id': experimentId,
        'variant': variant,
      },
    );
  }
}
