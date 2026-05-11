import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:skillshare/features/auth/domain/entities/user_entity.dart';
import 'package:skillshare/features/auth/domain/use_cases/login_use_case.dart';
import 'package:skillshare/features/auth/presentation/views/login_screen.dart';
import 'package:skillshare/features/home/presentation/view_models/home_view_model.dart';
import 'package:skillshare/features/search/presentation/view_models/search_view_model.dart';
import 'package:skillshare/providers/language_provider.dart';
import 'package:skillshare/providers/theme_provider.dart';
import 'package:skillshare/i18n/app_localizations.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'package:skillshare/features/auth/domain/repositories/auth_repository.dart';

// Manual Mock for LoginUseCase
class MockLoginUseCase implements LoginUseCase {
  @override
  AuthRepository get repository => throw UnimplementedError();

  bool wasExecuted = false;
  String? lastEmail;
  String? lastPassword;
  
  bool shouldSucceed = true;
  String? errorToThrow;

  @override
  Future<(UserEntity, String)> execute(String email, String password) async {
    wasExecuted = true;
    lastEmail = email;
    lastPassword = password;

    if (!shouldSucceed) {
      throw Exception(errorToThrow ?? 'Login failed');
    }

    return (
      UserEntity(userId: 1, email: email, password: password),
      'mock_token'
    );
  }
}

void main() {
  final sl = GetIt.instance;
  late MockLoginUseCase mockLoginUseCase;

  setUp(() async {
    // Reset GetIt
    await sl.reset();
    
    mockLoginUseCase = MockLoginUseCase();
    sl.registerSingleton<LoginUseCase>(mockLoginUseCase);

    // Mock SharedPreferences
    SharedPreferences.setMockInitialValues({});
  });

  Widget createWidgetUnderTest() {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => HomeViewModel()),
        ChangeNotifierProvider(create: (_) => LanguageProvider()),
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => SearchViewModel()),
      ],
      child: MaterialApp(
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: LanguageProvider.supportedLocales,
        home: const LoginScreen(),
        routes: {
          '/home': (context) => const Scaffold(body: Text('Home Screen')),
        },
      ),
    );
  }

  testWidgets('Login screen shows validation errors when fields are empty', (WidgetTester tester) async {
    await tester.pumpWidget(createWidgetUnderTest());
    await tester.pumpAndSettle();

    // Tap login button without entering anything
    await tester.tap(find.byType(ElevatedButton)); // Assuming SignInButton has an ElevatedButton
    await tester.pumpAndSettle();

    // Verify use case was NOT called
    expect(mockLoginUseCase.wasExecuted, false);
    
    // Check for validation messages (these depend on your arb files/localizations)
    // For now, we just check that the use case wasn't called.
  });

  testWidgets('Successful login navigates to home', (WidgetTester tester) async {
    await tester.pumpWidget(createWidgetUnderTest());
    await tester.pumpAndSettle();

    // Enter credentials
    await tester.enterText(find.byType(TextFormField).at(0), 'test@example.com');
    await tester.enterText(find.byType(TextFormField).at(1), 'password123');

    // Tap login button
    await tester.tap(find.byType(ElevatedButton));
    await tester.pumpAndSettle();

    // Verify use case was called with correct data
    expect(mockLoginUseCase.wasExecuted, true);
    expect(mockLoginUseCase.lastEmail, 'test@example.com');
    expect(mockLoginUseCase.lastPassword, 'password123');

    // Verify navigation to home (Home Screen text should appear)
    expect(find.text('Home Screen'), findsOneWidget);
  });

  testWidgets('Failed login shows error modal', (WidgetTester tester) async {
    mockLoginUseCase.shouldSucceed = false;
    mockLoginUseCase.errorToThrow = 'Invalid credentials';

    await tester.pumpWidget(createWidgetUnderTest());
    await tester.pumpAndSettle();

    // Enter credentials
    await tester.enterText(find.byType(TextFormField).at(0), 'wrong@example.com');
    await tester.enterText(find.byType(TextFormField).at(1), 'wrongpass');

    // Tap login button
    await tester.tap(find.byType(ElevatedButton));
    await tester.pumpAndSettle();

    // Verify use case was called
    expect(mockLoginUseCase.wasExecuted, true);

    // Verify that the error modal is shown
    expect(find.byType(AlertDialog), findsOneWidget);
  });
}
