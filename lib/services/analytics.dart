import 'package:firebase_analytics/firebase_analytics.dart';

class Analytics {
  static final FirebaseAnalytics _analytics = FirebaseAnalytics.instance;

  /// Custom logEvent implementation that maps to Firebase Analytics logEvent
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

  /// Sets the user's experiment/feature variant (variant A, B, etc.)
  static Future<void> setVariant(String variant) async {
    await setUserProperty(name: 'variant', value: variant);
  }

  /// Tracking Plan: sign_up
  static Future<void> logSignUp({String? method}) async {
    await logEvent(
      name: 'sign_up',
      parameters: {
        if (method != null) 'method': method,
      },
    );
  }

  /// Tracking Plan: group_join
  static Future<void> logGroupJoin({
    required int groupId,
    required String source, // e.g. 'recommendation', 'search', 'explorer'
  }) async {
    await logEvent(
      name: 'group_join',
      parameters: {
        'group_id': groupId,
        'source': source,
      },
    );
  }

  /// Tracking Plan: group_create
  static Future<void> logGroupCreate({
    required int groupId,
    required String name,
  }) async {
    await logEvent(
      name: 'group_create',
      parameters: {
        'group_id': groupId,
        'name': name,
      },
    );
  }

  /// Tracking Plan: resource_uploaded
  static Future<void> logResourceUploaded({
    required String resourceType, // e.g. 'pdf', 'image', 'audio'
    required String name,
    required int groupId,
  }) async {
    await logEvent(
      name: 'resource_uploaded',
      parameters: {
        'resource_type': resourceType,
        'name': name,
        'group_id': groupId,
      },
    );
  }

  /// Tracking Plan: message_sent
  static Future<void> logMessageSent({
    required int groupId,
    required String messageType, // e.g. 'text', 'audio', 'system'
  }) async {
    await logEvent(
      name: 'message_sent',
      parameters: {
        'group_id': groupId,
        'message_type': messageType,
      },
    );
  }

  /// Tracking Plan: notification_received
  static Future<void> logNotificationReceived({
    required String title,
    required String type,
  }) async {
    await logEvent(
      name: 'notification_received',
      parameters: {
        'title': title,
        'type': type,
      },
    );
  }

  /// Tracking Plan: notification_opened
  static Future<void> logNotificationOpened({
    required String title,
    required String type,
  }) async {
    await logEvent(
      name: 'notification_opened',
      parameters: {
        'title': title,
        'type': type,
      },
    );
  }

  /// Tracking Plan: recommendation_shown
  static Future<void> logRecommendationShown({
    required String location, // e.g. 'onboarding', 'home'
    required List<int> groupIds,
  }) async {
    await logEvent(
      name: 'recommendation_shown',
      parameters: {
        'location': location,
        'group_ids': groupIds.join(','),
      },
    );
  }

  /// Tracking Plan: recommendation_clicked
  static Future<void> logRecommendationClicked({
    required String location, // e.g. 'onboarding', 'home'
    required int groupId,
  }) async {
    await logEvent(
      name: 'recommendation_clicked',
      parameters: {
        'location': location,
        'group_id': groupId,
      },
    );
  }

  /// Tracking Plan: group_welcome_shown
  static Future<void> logGroupWelcomeShown({
    required int groupId,
  }) async {
    await logEvent(
      name: 'group_welcome_shown',
      parameters: {
        'group_id': groupId,
      },
    );
  }

  /// Tracking Plan: funnel_step
  /// Flujo registro -> perfil -> unión a grupo
  static Future<void> logFunnelStep({
    required String step, // e.g. 'registro', 'perfil', 'union_grupo'
    required int stepNumber, // 1, 2, 3
    String? extraInfo,
  }) async {
    await logEvent(
      name: 'funnel_step',
      parameters: {
        'step': step,
        'step_number': stepNumber,
        if (extraInfo != null) 'extra_info': extraInfo,
      },
    );
  }
}
