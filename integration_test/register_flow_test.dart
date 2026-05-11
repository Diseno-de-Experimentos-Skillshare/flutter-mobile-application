import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:get_it/get_it.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:skillshare/core/dependency_injection.dart';
import 'package:skillshare/features/auth/domain/use_cases/login_use_case.dart';
import 'package:skillshare/features/auth/domain/use_cases/register_use_case.dart';
import 'package:skillshare/features/auth/domain/entities/user_entity.dart';
import 'package:skillshare/features/auth/domain/repositories/auth_repository.dart';
import 'package:skillshare/main.dart' as app;

// Manual Mock for RegisterUseCase
class MockRegisterUseCase implements RegisterUseCase {
  @override
  AuthRepository get repository => throw UnimplementedError();

  @override
  Future<UserEntity> execute(UserEntity user) async {
    return user.copyWith(userId: 1);
  }
}

// Manual Mock for LoginUseCase
class MockLoginUseCase implements LoginUseCase {
  @override
  AuthRepository get repository => throw UnimplementedError();

  @override
  Future<(UserEntity, String)> execute(String email, String password) async {
    return (
      UserEntity(userId: 1, email: email, password: password),
      'mock_registration_token'
    );
  }
}

// Manual Mock for Dio (to handle student profile creation)
class MockDio implements Dio {
  @override
  Future<Response<T>> post<T>(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    ProgressCallback? onSendProgress,
    ProgressCallback? onReceiveProgress,
  }) async {
    return Response(
      requestOptions: RequestOptions(path: path),
      statusCode: 201,
      data: {'message': 'Student created'} as T,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  group('Registration Integration Test', () {
    final sl = GetIt.instance;

    setUp(() async {
      await sl.reset();
      SharedPreferences.setMockInitialValues({});
      setupDependencies();
    });

    testWidgets('Complete registration flow: from login to home',
        (WidgetTester tester) async {
      // 0. Setup Mocks
      sl.allowReassignment = true;
      sl.registerSingleton<RegisterUseCase>(MockRegisterUseCase());
      sl.registerSingleton<LoginUseCase>(MockLoginUseCase());
      sl.registerSingleton<Dio>(MockDio());

      // Start the app
      await app.main();
      await tester.pumpAndSettle();

      // 1. Navigate to Sign Up from Login Screen
      final signUpLink = find.text('Sign up');
      await tester.tap(signUpLink);
      await tester.pumpAndSettle();

      // 2. Sign Up Screen: Email and Password
      await tester.enterText(find.byType(TextFormField).at(0), 'new@example.com');
      await tester.enterText(find.byType(TextFormField).at(1), 'password123');
      await tester.enterText(find.byType(TextFormField).at(2), 'password123');
      
      // Accept Terms
      await tester.tap(find.byType(Checkbox));
      await tester.pumpAndSettle();
      
      // Tap "Sign up" button
      await tester.tap(find.text('Sign up'));
      await tester.pumpAndSettle();

      // 3. Welcome Screen
      expect(find.textContaining('Welcome'), findsOneWidget);
      await tester.tap(find.text('Start'));
      await tester.pumpAndSettle();

      // 4. About Yourself Screen
      final firstNameField = find.byType(TextFormField).at(0);
      await tester.enterText(firstNameField, 'John');
      
      final lastNameField = find.byType(TextFormField).at(1);
      await tester.enterText(lastNameField, 'Doe');
      
      final dayField = find.byType(TextFormField).at(2);
      await tester.enterText(dayField, '15'); // Day
      
      final yearField = find.byType(TextFormField).at(3);
      await tester.enterText(yearField, '1995'); // Year
      
      // Select Month
      final monthDropdown = find.byType(DropdownButtonFormField<String>);
      await tester.ensureVisible(monthDropdown);
      await tester.tap(monthDropdown);
      await tester.pumpAndSettle();
      // Dropdown items are often in a different layer, but they should be findable by text
      await tester.tap(find.text('January').last);
      await tester.pumpAndSettle();
      
      final continueButton1 = find.text('Continue');
      await tester.ensureVisible(continueButton1);
      await tester.tap(continueButton1);
      await tester.pumpAndSettle();

      // 5. Academic World Screen
      // Select Region
      final regionDropdown = find.byType(DropdownButtonFormField<String>);
      await tester.ensureVisible(regionDropdown);
      await tester.tap(regionDropdown);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lima').last);
      await tester.pumpAndSettle();
      
      final eduCenterField = find.byType(TextFormField).at(0);
      await tester.enterText(eduCenterField, 'Test University');
      
      // Select Student Type
      final studentType = find.text('University');
      await tester.ensureVisible(studentType);
      await tester.tap(studentType);
      await tester.pumpAndSettle();
      
      final continueButton2 = find.text('Continue');
      await tester.ensureVisible(continueButton2);
      await tester.tap(continueButton2);
      await tester.pumpAndSettle();

      // 6. Personal Identity Screen
      final nicknameField = find.byType(TextFormField).at(0);
      await tester.enterText(nicknameField, 'johndoe123');
      
      // Select Gender
      final maleGender = find.text('Male');
      await tester.ensureVisible(maleGender);
      await tester.tap(maleGender);
      await tester.pumpAndSettle();
      
      final continueButton3 = find.text('Continue');
      await tester.ensureVisible(continueButton3);
      await tester.tap(continueButton3);
      // This part includes async calls (Register, Login, Create Student)
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();

      // 7. Completion Screen
      expect(find.textContaining('All done'), findsOneWidget);
      await tester.tap(find.text('Go home'));
      await tester.pumpAndSettle();

      // 8. Verify we are on Home Screen
      expect(find.text('SkillShare'), findsWidgets);
    });
  });
}
