import 'package:flutter/material.dart';
import 'package:skillshare/core/themes/app_theme.dart';
import 'package:skillshare/features/auth/application/auth_service.dart';
import 'package:skillshare/features/groups/services/group_service.dart';
import 'package:skillshare/services/analytics.dart';
import 'package:skillshare/features/register/presentation/views/completion_screen.dart';

class OnboardingRecommendationsScreen extends StatefulWidget {
  final String nickname;

  const OnboardingRecommendationsScreen({
    super.key,
    required this.nickname,
  });

  @override
  State<OnboardingRecommendationsScreen> createState() => _OnboardingRecommendationsScreenState();
}

class _OnboardingRecommendationsScreenState extends State<OnboardingRecommendationsScreen> {
  List<Map<String, dynamic>> _recommendedGroups = [];
  Set<int> _joinedGroupIds = {};
  bool _isLoading = true;
  String? _token;

  @override
  void initState() {
    super.initState();
    _fetchRecommendations();
  }

  Future<void> _fetchRecommendations() async {
    try {
      final token = await AuthService.getAuthToken();
      if (token == null) throw Exception('No token found');
      _token = token;

      final groups = await GroupService.getOnboardingRecommendations(token);
      
      setState(() {
        _recommendedGroups = groups;
        _isLoading = false;
      });

      // Log recommendation_shown event
      final groupIds = groups.map((g) => (g['id'] as num).toInt()).toList();
      await Analytics.logRecommendationShown(
        location: 'onboarding',
        groupIds: groupIds,
      );
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      print('Error fetching onboarding recommendations: $e');
    }
  }

  Future<void> _joinGroup(int groupId) async {
    if (_token == null) return;

    // Log recommendation_clicked
    await Analytics.logRecommendationClicked(
      location: 'onboarding',
      groupId: groupId,
    );

    // Call service to join
    final success = await GroupService.joinGroup(groupId, _token!, source: 'recommendation');
    if (success) {
      setState(() {
        _joinedGroupIds.add(groupId);
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Successfully joined the group!'),
          backgroundColor: Colors.green,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to join group'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _onContinue() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => CompletionScreen(nickname: widget.nickname),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundPrimary,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 30),
              Text(
                'Recommended for You',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textImportant,
                  fontFamily: 'Sarabun',
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Join some recommended study groups to kickstart your learning journey.',
                style: TextStyle(
                  fontSize: 15,
                  color: AppTheme.textGeneral,
                  fontFamily: 'Sarabun',
                ),
              ),
              const SizedBox(height: 20),
              Expanded(
                child: _isLoading
                    ? Center(
                        child: CircularProgressIndicator(
                          color: AppTheme.highlightedElement,
                        ),
                      )
                    : _recommendedGroups.isEmpty
                        ? _buildEmptyState()
                        : _buildGroupsList(),
              ),
              const SizedBox(height: 20),
              _buildContinueButton(),
              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.school_outlined, size: 64, color: AppTheme.iconLessImportant),
          const SizedBox(height: 16),
          Text(
            'No recommended groups found',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: AppTheme.textImportant,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'You can search and join groups from the homepage.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              color: AppTheme.textGeneral,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGroupsList() {
    return ListView.builder(
      itemCount: _recommendedGroups.length,
      itemBuilder: (context, index) {
        final group = _recommendedGroups[index];
        final groupId = (group['id'] as num).toInt();
        final isJoined = _joinedGroupIds.contains(groupId);

        return Card(
          margin: const EdgeInsets.only(bottom: 16),
          color: AppTheme.backgroundSecondary,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    width: 70,
                    height: 70,
                    color: Colors.grey.shade200,
                    child: group['coverImage'] != null && (group['coverImage'] as String).isNotEmpty
                        ? Image.network(
                            group['coverImage'],
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) =>
                                const Icon(Icons.group, size: 30, color: Colors.grey),
                          )
                        : const Icon(Icons.group, size: 30, color: Colors.grey),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        group['name'] ?? 'Unnamed Group',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textImportant,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        group['description'] ?? 'No description available',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          color: AppTheme.textGeneral,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Icon(Icons.people_outline, size: 14, color: AppTheme.iconLessImportant),
                          const SizedBox(width: 4),
                          Text(
                            '${group['memberCount'] ?? 0} members',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppTheme.iconLessImportant,
                            ),
                          ),
                          if (group['reason'] != null) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: AppTheme.highlightedElement.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                group['reason'],
                                style: TextStyle(
                                  fontSize: 10,
                                  color: AppTheme.highlightedElement,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                ElevatedButton(
                  onPressed: isJoined ? null : () => _joinGroup(groupId),
                  style: ElevatedButton.styleFrom(
                    elevation: 0,
                    backgroundColor: isJoined ? Colors.green.shade100 : AppTheme.highlightedElement,
                    foregroundColor: isJoined ? Colors.green.shade800 : Colors.white,
                    disabledBackgroundColor: Colors.green.shade100,
                    disabledForegroundColor: Colors.green.shade800,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  ),
                  child: isJoined
                      ? const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.check, size: 14),
                            SizedBox(width: 2),
                            Text('Joined', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                          ],
                        )
                      : const Text('Join', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildContinueButton() {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton(
        onPressed: _onContinue,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppTheme.highlightedElement,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: const Text(
          'Continue',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
