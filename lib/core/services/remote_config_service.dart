import 'package:firebase_remote_config/firebase_remote_config.dart';
import '../../services/analytics.dart';

class RemoteConfigService {
  static final FirebaseRemoteConfig _rc = FirebaseRemoteConfig.instance;

  static Future<void> init() async {
    await _rc.setConfigSettings(RemoteConfigSettings(
      fetchTimeout: const Duration(seconds: 10),
      minimumFetchInterval: Duration.zero, // Temporary zero duration for real-time testing
    ));

    await _rc.setDefaults(const {
      'onboarding_recommendation_enabled': false,
      'session_reminders_enabled': false,
      'first_resource_prompt_enabled': false,
      'chat_welcome_enabled': false,
      'home_recommendations_enabled': false,
    });

    await _rc.fetchAndActivate();

    // Determine variant based on enabled flags
    final bool onboarding = showOnboardingRecommendation;
    final bool session = showSessionReminders;
    final bool firstResource = showFirstResourcePrompt;
    final bool chatWelcome = showChatWelcome;
    final bool homeRec = showHomeRecommendations;

    String variant = 'Variant A (Control)';
    if (onboarding || session || firstResource || chatWelcome || homeRec) {
      variant = 'Variant B (Treatment)';
    }

    // Set user variant property
    await Analytics.setVariant(variant);
  }

  // Getters for UI use
  static bool get showOnboardingRecommendation => 
      _rc.getBool('onboarding_recommendation_enabled');

  static bool get showSessionReminders => 
      _rc.getBool('session_reminders_enabled');

  static bool get showFirstResourcePrompt => 
      _rc.getBool('first_resource_prompt_enabled');

  static bool get showChatWelcome => 
      _rc.getBool('chat_welcome_enabled');

  static bool get showHomeRecommendations => 
      _rc.getBool('home_recommendations_enabled');
}

