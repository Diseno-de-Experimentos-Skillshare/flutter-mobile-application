import 'dart:io';
import 'dart:convert';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:get_it/get_it.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:skillshare/core/dependency_injection.dart';
import 'package:skillshare/features/auth/application/auth_service.dart';
import 'package:skillshare/features/profile/services/student_service.dart';
import 'package:skillshare/features/groups/services/group_service.dart';
import 'package:skillshare/features/files/services/file_service.dart';
import 'package:skillshare/features/profile/domain/entities/student_entity.dart';
import 'package:skillshare/features/auth/domain/entities/user_entity.dart';
import 'package:skillshare/features/home/presentation/view_models/home_view_model.dart';
import 'package:skillshare/features/search/presentation/view_models/search_view_model.dart';
import 'package:skillshare/providers/language_provider.dart';
import 'package:skillshare/providers/theme_provider.dart';
import 'package:skillshare/main.dart';

// Mock StudentService
class MockStudentService extends StudentService {
  @override
  Future<Student?> getStudentByUserId(int userId) async {
    return Student(
      id: 1,
      firstName: 'Jane',
      lastName: 'Doe',
      nickname: 'janedoe',
      gender: 'female',
      educationalCenter: 'SkillShare Academy',
      region: 'Lima',
      country: 'Perú',
      dateBirth: DateTime(1995, 1, 1),
      userId: userId,
      user: UserEntity(
        userId: userId,
        email: 'jane@example.com',
        password: '',
        createdAt: '2023-01-01T00:00:00Z',
      ),
    );
  }
}

// Mock GroupService
class MockGroupService extends GroupService {
  @override
  Future<List<Map<String, dynamic>>> getUserGroupsInstance(int userId, String token) async {
    return [
      {
        'id': 101,
        'name': 'Design Patterns',
        'description': 'Advanced patterns in Dart',
        'memberCount': 25,
        'created_by': userId,
      },
      {
        'id': 102,
        'name': 'Flutter UI',
        'description': 'Beautiful interfaces',
        'memberCount': 100,
        'created_by': 999, // Someone else
      },
    ];
  }

  @override
  Future<List<Map<String, dynamic>>> getFeaturedGroupsInstance(int userId, String token) async => [];
  @override
  Future<List<Map<String, dynamic>>> getAllGroupsInstance(String token) async => [];
  @override
  Future<List<Map<String, dynamic>>> getAllSubjectsInstance(String token) async => [];
}

// Mock FileService
class MockFileService extends FileService {
  @override
  Future<List<Map<String, dynamic>>> getUserDocumentsInstance(String token) async {
    return [
      {'id': 1, 'title': 'notes.pdf'},
      {'id': 2, 'title': 'resume.docx'},
      {'id': 3, 'title': 'cheatsheet.png'},
    ];
  }
}

// Mock AuthService
class MockAuthService extends AuthService {
  @override
  Future<int?> getUserIdInstance() async => 1;
  @override
  Future<String?> getAuthTokenInstance() async => 'mock_token';
  @override
  Future<String?> getValidTokenInstance() async => 'mock_token';
  @override
  Future<int?> getStoredUserIdInstance() async => 1;
}

// Mock HTTP Client to bypass real network calls in AuthService
class MockHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) {
    return MockHttpClient();
  }
}

class MockHttpClient implements HttpClient {
  @override
  Future<HttpClientRequest> openUrl(String method, Uri url) async {
    return MockHttpClientRequest(url);
  }

  @override
  Future<HttpClientRequest> getUrl(Uri url) async {
    return openUrl('GET', url);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class MockHttpClientRequest implements HttpClientRequest {
  final Uri url;
  MockHttpClientRequest(this.url);

  @override
  final HttpHeaders headers = MockHttpHeaders();

  @override
  Future<HttpClientResponse> close() async {
    if (url.path.contains('validate-token')) {
      return MockHttpClientResponse(200, '{}');
    }
    return MockHttpClientResponse(404, '{}');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class MockHttpClientResponse implements HttpClientResponse {
  final int _statusCode;
  final String _body;
  MockHttpClientResponse(this._statusCode, this._body);

  @override
  int get statusCode => _statusCode;

  @override
  StreamSubscription<List<int>> listen(void Function(List<int> event)? onData,
      {Function? onError, void Function()? onDone, bool? cancelOnError}) {
    return Stream<List<int>>.fromIterable([utf8.encode(_body)])
        .listen(onData, onError: onError, onDone: onDone, cancelOnError: cancelOnError);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class MockHttpHeaders implements HttpHeaders {
  @override
  void set(String name, Object value, {bool preserveHeaderCase = false}) {}
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = MockHttpOverrides();

  group('Profile Integration Test', () {
    final sl = GetIt.instance;

    setUp(() async {
      await sl.reset();
      SharedPreferences.setMockInitialValues({
        'user_id': 1,
        'auth_token': 'mock_token',
      });
      setupDependencies();
    });

    testWidgets('View profile and verify statistics', (WidgetTester tester) async {
      // 0. Setup Mocks
      sl.allowReassignment = true;
      sl.registerSingleton<AuthService>(MockAuthService());
      sl.registerSingleton<StudentService>(MockStudentService());
      sl.registerSingleton<GroupService>(MockGroupService());
      sl.registerSingleton<FileService>(MockFileService());

      // Start the app
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => HomeViewModel()),
            ChangeNotifierProvider(create: (_) => LanguageProvider()),
            ChangeNotifierProvider(create: (_) => ThemeProvider()),
            ChangeNotifierProvider(create: (_) => SearchViewModel()),
          ],
          child: const SkillShareApp(),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Navigate to Profile Tab
      final profileTab = find.text('Profile');
      await tester.tap(profileTab);
      await tester.pumpAndSettle();

      // 2. Verify Profile Screen Data
      expect(find.text('Jane Doe'), findsOneWidget);
      expect(find.text('@janedoe'), findsOneWidget);
      expect(find.text('SkillShare Academy'), findsOneWidget);
      expect(find.text('Lima, Perú'), findsOneWidget);

      // 3. Verify Statistics
      // GroupsCount (Created): 1 ("Design Patterns" created_by: 1)
      // DocsCount: 3
      // FriendsCount (Joined but not created): 1 ("Flutter UI" created_by: 999)
      
      // We look for the numbers in the ProfileStatsWidget
      expect(find.text('1'), findsNWidgets(2)); // One for groups, one for friends
      expect(find.text('3'), findsOneWidget); // For docs

      // 4. Verify Group Cards
      expect(find.text('Design Patterns'), findsOneWidget);
      expect(find.text('Flutter UI'), findsOneWidget);
      
      // 5. Verify "Ver todos" button is present
      expect(find.text('Ver todos'), findsOneWidget);
    });
  });
}

