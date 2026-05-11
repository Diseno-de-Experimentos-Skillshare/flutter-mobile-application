import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:get_it/get_it.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:skillshare/core/dependency_injection.dart';
import 'package:skillshare/features/auth/domain/use_cases/login_use_case.dart';
import 'package:skillshare/features/auth/domain/entities/user_entity.dart';
import 'package:skillshare/features/auth/domain/repositories/auth_repository.dart';
import 'package:skillshare/main.dart' as app;

// Manual Mock for LoginUseCase (needed when we logout and go back to login screen)
class MockLoginUseCase implements LoginUseCase {
  @override
  AuthRepository get repository => throw UnimplementedError();

  @override
  Future<(UserEntity, String)> execute(String email, String password) async {
    return (
      UserEntity(userId: 1, email: email, password: password),
      'mock_token'
    );
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  group('Settings and Logout Integration Test', () {
    final sl = GetIt.instance;

    setUp(() async {
      await sl.reset();
      // Mock SharedPreferences to be already logged in
      SharedPreferences.setMockInitialValues({
        'user_id': 1,
        'user_email': 'test@example.com',
        'auth_token': 'mock_token',
        'selected_language': 'en',
      });
      setupDependencies();
    });

    testWidgets('Change language and logout flow', (WidgetTester tester) async {
      // 0. Setup Mock
      sl.allowReassignment = true;
      sl.registerSingleton<LoginUseCase>(MockLoginUseCase());

      // Start the app
      // It should start at BottomNavigationScreen because we mocked the login state
      await app.main();
      await tester.pumpAndSettle();

      // 1. Verify we are on Home Screen (part of BottomNavigationScreen)
      // Note: Home Screen might show an error modal because of failed network calls,
      // but the UI should still be accessible.
      
      // If an error modal appears, we might need to dismiss it
      if (find.text('OK').evaluate().isNotEmpty) {
        await tester.tap(find.text('OK'));
        await tester.pumpAndSettle();
      }

      // 2. Open Settings
      final settingsIcon = find.byIcon(Icons.settings);
      expect(settingsIcon, findsOneWidget);
      await tester.tap(settingsIcon);
      await tester.pumpAndSettle();

      // 3. Verify Settings Screen
      expect(find.text('Settings'), findsOneWidget);

      // 4. Change Language to Spanish
      await tester.tap(find.text('Language'));
      await tester.pumpAndSettle();
      
      await tester.tap(find.text('Spanish'));
      await tester.pumpAndSettle();

      // 5. Verify language changed (Title should be "Configuración")
      expect(find.text('Configuración'), findsOneWidget);

      // 6. Logout
      // The logout item has "Cerrar sesión" hardcoded or translated
      final logoutItem = find.text('Cerrar sesión');
      expect(logoutItem, findsOneWidget);
      await tester.tap(logoutItem);
      await tester.pumpAndSettle();

      // 7. Verify we are on Login Screen
      // The login screen title in Spanish is "Inicia sesión en tu cuenta"
      expect(find.text('Inicia sesión en tu cuenta'), findsOneWidget);
    });
  });
}
