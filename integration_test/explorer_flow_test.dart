import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:get_it/get_it.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:skillshare/core/dependency_injection.dart';
import 'package:skillshare/features/search/presentation/view_models/search_view_model.dart';
import 'package:skillshare/features/home/presentation/view_models/home_view_model.dart';
import 'package:skillshare/providers/language_provider.dart';
import 'package:skillshare/providers/theme_provider.dart';
import 'package:skillshare/main.dart';

// Mock SearchViewModel to provide canned data without network calls
class MockSearchViewModel extends SearchViewModel {
  List<Map<String, dynamic>> _mockAllGroups = [];
  List<Map<String, dynamic>> _mockFilteredGroups = [];
  List<Map<String, dynamic>> _mockSubjects = [];
  bool _mockIsLoading = false;
  bool _mockIsSearching = false;

  @override
  bool get isLoading => _mockIsLoading;
  @override
  bool get isSearching => _mockIsSearching;
  @override
  List<Map<String, dynamic>> get allGroups => _mockAllGroups;
  @override
  List<Map<String, dynamic>> get filteredGroups => _mockFilteredGroups;
  @override
  List<Map<String, dynamic>> get subjects => _mockSubjects;
  @override
  List<Map<String, dynamic>> get recommendedGroups => _mockAllGroups.take(2).toList();
  @override
  List<Map<String, dynamic>> get popularGroups => _mockAllGroups.take(2).toList();
  @override
  List<Map<String, dynamic>> get trendingGroups => _mockAllGroups.take(2).toList();

  void setMockData({
    required List<Map<String, dynamic>> groups,
    required List<Map<String, dynamic>> subjects,
  }) {
    _mockAllGroups = groups;
    _mockFilteredGroups = groups;
    _mockSubjects = subjects;
    notifyListeners();
  }

  @override
  Future<void> loadData() async {
    // Do nothing, data is set manually
  }

  @override
  void filterGroups(String query) {
    _mockIsSearching = query.isNotEmpty;
    if (query.isEmpty) {
      _mockFilteredGroups = _mockAllGroups;
    } else {
      _mockFilteredGroups = _mockAllGroups
          .where((g) => g['name'].toString().toLowerCase().contains(query.toLowerCase()))
          .toList();
    }
    notifyListeners();
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  group('Explorer and Search Integration Test', () {
    final sl = GetIt.instance;

    setUp(() async {
      await sl.reset();
      SharedPreferences.setMockInitialValues({
        'user_id': 1,
        'auth_token': 'mock_token',
      });
      setupDependencies();
    });

    testWidgets('Navigate to Explorer, view groups and search',
        (WidgetTester tester) async {
      final mockSearchVM = MockSearchViewModel();
      
      // Provide some mock data
      mockSearchVM.setMockData(
        groups: [
          {'id': 1, 'name': 'Flutter Masters', 'memberCount': 15, 'createdAt': '2024-01-01T00:00:00Z', 'description': 'Learn Flutter'},
          {'id': 2, 'name': 'Python for Beginners', 'memberCount': 50, 'createdAt': '2024-01-01T00:00:00Z', 'description': 'Learn Python'},
        ],
        subjects: [
          {'id': 1, 'name': 'Programming', 'groupCount': 10},
          {'id': 2, 'name': 'Mathematics', 'groupCount': 5},
        ],
      );

      // Start the app with mocked ViewModels
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<HomeViewModel>(create: (_) => HomeViewModel()),
            ChangeNotifierProvider<LanguageProvider>(create: (_) => LanguageProvider()),
            ChangeNotifierProvider<ThemeProvider>(create: (_) => ThemeProvider()),
            ChangeNotifierProvider<SearchViewModel>.value(value: mockSearchVM),
          ],
          child: const SkillShareApp(),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Navigate to Explorer Tab
      final explorerTab = find.text('Explorer');
      await tester.tap(explorerTab);
      await tester.pumpAndSettle();

      // 2. Verify Explorer Screen is shown
      expect(find.text('Search groups, subjects, topics...'), findsOneWidget);
      
      // 3. Verify mock data is visible
      // Depending on how they are displayed, we might search for text
      expect(find.text('Flutter Masters'), findsWidgets);
      expect(find.text('Python for Beginners'), findsWidgets);

      // 4. Test Search Functionality
      final searchField = find.byType(TextField);
      await tester.enterText(searchField, 'Flutter');
      await tester.pumpAndSettle();

      // Verify filtered results
      expect(find.text('Flutter Masters'), findsWidgets);
      expect(find.text('Python for Beginners'), findsNothing);

      // 5. Clear Search
      await tester.enterText(searchField, '');
      await tester.pumpAndSettle();

      // Verify all results back
      expect(find.text('Flutter Masters'), findsWidgets);
      expect(find.text('Python for Beginners'), findsWidgets);
    });
  });
}
