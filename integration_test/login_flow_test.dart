import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:get_it/get_it.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:skillshare/core/dependency_injection.dart';
import 'package:skillshare/main.dart' as app;
import 'package:skillshare/features/auth/domain/use_cases/login_use_case.dart';
import 'package:skillshare/features/auth/domain/entities/user_entity.dart';
import 'package:skillshare/features/auth/domain/repositories/auth_repository.dart';

// Manual Mock for Integration Test
class MockLoginUseCase implements LoginUseCase {
  @override
  AuthRepository get repository => throw UnimplementedError();

  @override
  Future<(UserEntity, String)> execute(String email, String password) async {
    // Simulate network delay
    await Future.delayed(const Duration(seconds: 2));

    if (email == 'test@example.com' && password == 'password123') {
      return (
        UserEntity(userId: 1, email: email, password: password),
        'mock_integration_token'
      );
    }
    throw Exception('Invalid credentials');
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  group('Login Integration Test', () {
    final sl = GetIt.instance;

    setUp(() async {
      // In integration tests, we need to be careful with GetIt if the app 
      // already initializes it. Since main() calls setupDependencies(),
      // we might want to override the LoginUseCase AFTER the app starts
      // or ensure it's not registered yet.
      // For this example, we'll assume we can override it.
      await sl.reset();
      SharedPreferences.setMockInitialValues({});
    });

    testWidgets('Complete login flow: fill fields, submit, and see home',
        (WidgetTester tester) async {
      // 0. Ensure dependencies are set up but overridden
      setupDependencies();
      sl.allowReassignment = true;
      sl.registerSingleton<LoginUseCase>(MockLoginUseCase());

      // Start the app
      await app.main();
      await tester.pumpAndSettle();

      // 1. Verify we are on Login Screen
      expect(find.text('Login to your Account'), findsOneWidget);

      // 2. Enter Email
      final emailField = find.byType(TextFormField).at(0);
      await tester.enterText(emailField, 'test@example.com');
      
      // 3. Enter Password
      final passwordField = find.byType(TextFormField).at(1);
      await tester.enterText(passwordField, 'password123');

      // 4. Tap Sign In
      final signInButton = find.byType(ElevatedButton);
      await tester.tap(signInButton);

      // 5. Wait for the mock delay and navigation
      // We use a loop or a specific duration because pumpAndSettle might 
      // not catch the navigation immediately after the delay
      await tester.pump(); // Start the async call
      await tester.pump(const Duration(seconds: 1)); // Mid delay
      await tester.pumpAndSettle(); // Finalize

      // 6. Verify navigation to Home Screen
      // (The actual BottomNavigationScreen content)
      // Searching for a text that only exists in Home
      expect(find.text('SkillShare'), findsWidgets); 
    });
  });
}
